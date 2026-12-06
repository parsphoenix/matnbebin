import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../logging/secure_logger.dart';

/// Connectivity and battery status snapshot observed at runtime.
class ConnectivityBatterySnapshot {
  const ConnectivityBatterySnapshot({
    required this.isOffline,
    required this.isOnCellular,
    required this.isOnWifi,
    required this.switchedToCellular,
    required this.isBatterySaver,
    required this.batteryLevel,
  });

  final bool isOffline;
  final bool isOnCellular;
  final bool isOnWifi;
  final bool switchedToCellular;
  final bool isBatterySaver;
  final int batteryLevel;
}

/// Watches network transitions (Wi-Fi -> Cellular / Offline) and battery saver.
class DeviceResourceMonitor {
  DeviceResourceMonitor({
    Connectivity? connectivity,
    Battery? battery,
    required this.logger,
  })  : _connectivity = connectivity ?? Connectivity(),
        _battery = battery ?? Battery();

  final Connectivity _connectivity;
  final Battery _battery;
  final SecureLogger logger;

  final StreamController<ConnectivityBatterySnapshot> _controller =
      StreamController<ConnectivityBatterySnapshot>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<BatteryState>? _batterySub;
  bool _wasWifi = false;
  bool _isOffline = false;
  bool _isCellular = false;
  bool _isWifi = false;

  /// Broadcast stream of connectivity and battery transitions.
  Stream<ConnectivityBatterySnapshot> get stream => _controller.stream;

  /// Begins listening to platform connectivity and battery telemetry.
  Future<ConnectivityBatterySnapshot> start() async {
    final initialResults = await _connectivity.checkConnectivity();
    final initial = await _buildSnapshot(initialResults, checkTransition: false);

    await _connSub?.cancel();
    _connSub = _connectivity.onConnectivityChanged.listen((results) async {
      final snap = await _buildSnapshot(results, checkTransition: true);
      if (!_controller.isClosed) {
        _controller.add(snap);
      }
    });

    await _batterySub?.cancel();
    _batterySub = _battery.onBatteryStateChanged.listen((_) async {
      final current = await _connectivity.checkConnectivity();
      final snap = await _buildSnapshot(current, checkTransition: false);
      if (!_controller.isClosed) {
        _controller.add(snap);
      }
    });

    return initial;
  }

  /// Queries current snapshot immediately.
  Future<ConnectivityBatterySnapshot> readCurrent() async {
    final results = await _connectivity.checkConnectivity();
    return _buildSnapshot(results, checkTransition: false);
  }

  Future<ConnectivityBatterySnapshot> _buildSnapshot(
    List<ConnectivityResult> results, {
    required bool checkTransition,
  }) async {
    final hasWifi = results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
    final hasCellular = results.contains(ConnectivityResult.mobile);
    final offline = results.isEmpty ||
        (results.length == 1 && results.first == ConnectivityResult.none);

    final switched = checkTransition && _wasWifi && !hasWifi && hasCellular;
    _wasWifi = hasWifi;
    _isOffline = offline;
    _isCellular = hasCellular && !hasWifi;
    _isWifi = hasWifi;

    var batterySaver = false;
    var batteryLevel = 100;
    try {
      batterySaver = await _battery.isInBatterySaveMode;
      batteryLevel = await _battery.batteryLevel;
    } catch (e) {
      logger.warning('ResourceMonitor', 'Battery telemetry unavailable: $e');
    }

    return ConnectivityBatterySnapshot(
      isOffline: _isOffline,
      isOnCellular: _isCellular,
      isOnWifi: _isWifi,
      switchedToCellular: switched,
      isBatterySaver: batterySaver,
      batteryLevel: batteryLevel,
    );
  }

  Future<void> dispose() async {
    await _connSub?.cancel();
    await _batterySub?.cancel();
    await _controller.close();
  }
}
