import Foundation

/// Shared lightweight file-backed ring buffer used by MatnbebinBroadcastExtension
/// and the Runner host app via App Groups (`group.com.matnbebin.app`).
///
/// Header layout (16 bytes):
/// - [0..7]  writeOffset (UInt64, monotonically increasing byte cursor)
/// - [8..15] readOffset  (UInt64, monotonically increasing byte cursor)
final class AppGroupAudioRingBuffer {
    static let appGroupId = "group.com.matnbebin.app"
    static let fileName = "matnbebin_audio_ring.bin"
    static let darwinNotificationName = "com.matnbebin.app.audioChunkReady" as CFString
    static let headerBytes = 16
    static let capacityBytes = 512 * 1024 // 512 KB (~16 seconds of 16kHz PCM16)

    private let fileUrl: URL?

    init() {
        if let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroupId
        ) {
            self.fileUrl = container.appendingPathComponent(Self.fileName)
        } else {
            self.fileUrl = nil
        }
        ensureAllocated()
    }

    var isAvailable: Bool { fileUrl != nil }

    func reset() {
        guard let url = fileUrl else { return }
        var zeros = Data(count: Self.headerBytes)
        try? zeros.write(to: url, options: .atomic)
    }

    func writePcm(_ pcmData: Data) {
        guard let url = fileUrl, !pcmData.isEmpty else { return }
        guard let handle = try? FileHandle(forUpdating: url) else { return }
        defer { try? handle.close() }

        let totalSize = Self.headerBytes + Self.capacityBytes
        let currentLength = (try? handle.seekToEnd()) ?? 0
        if currentLength < totalSize {
            try? handle.truncate(atOffset: UInt64(totalSize))
        }

        try? handle.seek(toOffset: 0)
        let header = handle.readData(ofLength: Self.headerBytes)
        guard header.count == Self.headerBytes else { return }

        var writeCursor = header.withUnsafeBytes { $0.load(fromByteOffset: 0, as: UInt64.self) }
        let bytesToWrite = min(pcmData.count, Self.capacityBytes)
        let startRing = Int(writeCursor % UInt64(Self.capacityBytes))
        let firstPart = min(bytesToWrite, Self.capacityBytes - startRing)
        let secondPart = bytesToWrite - firstPart

        try? handle.seek(toOffset: UInt64(Self.headerBytes + startRing))
        handle.write(pcmData.prefix(firstPart))
        if secondPart > 0 {
            try? handle.seek(toOffset: UInt64(Self.headerBytes))
            handle.write(pcmData.subdata(in: firstPart..<(firstPart + secondPart)))
        }

        writeCursor &+= UInt64(bytesToWrite)
        var newWrite = writeCursor
        let writeData = Data(bytes: &newWrite, count: 8)
        try? handle.seek(toOffset: 0)
        handle.write(writeData)

        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(Self.darwinNotificationName),
            nil,
            nil,
            true
        )
    }

    func readAvailablePcm() -> Data {
        guard let url = fileUrl else { return Data() }
        guard let handle = try? FileHandle(forUpdating: url) else { return Data() }
        defer { try? handle.close() }

        try? handle.seek(toOffset: 0)
        let header = handle.readData(ofLength: Self.headerBytes)
        guard header.count == Self.headerBytes else { return Data() }

        let writeCursor = header.withUnsafeBytes { $0.load(fromByteOffset: 0, as: UInt64.self) }
        var readCursor = header.withUnsafeBytes { $0.load(fromByteOffset: 8, as: UInt64.self) }
        guard writeCursor > readCursor else { return Data() }

        let unread = Int(min(writeCursor - readCursor, UInt64(Self.capacityBytes)))
        let startRing = Int(readCursor % UInt64(Self.capacityBytes))
        let firstPart = min(unread, Self.capacityBytes - startRing)
        let secondPart = unread - firstPart

        var output = Data()
        try? handle.seek(toOffset: UInt64(Self.headerBytes + startRing))
        output.append(handle.readData(ofLength: firstPart))
        if secondPart > 0 {
            try? handle.seek(toOffset: UInt64(Self.headerBytes))
            output.append(handle.readData(ofLength: secondPart))
        }

        readCursor = writeCursor
        var newRead = readCursor
        let readData = Data(bytes: &newRead, count: 8)
        try? handle.seek(toOffset: 8)
        handle.write(readData)
        return output
    }

    private func ensureAllocated() {
        guard let url = fileUrl else { return }
        if !FileManager.default.fileExists(atPath: url.path) {
            let empty = Data(count: Self.headerBytes + Self.capacityBytes)
            try? empty.write(to: url, options: .atomic)
        }
    }
}
