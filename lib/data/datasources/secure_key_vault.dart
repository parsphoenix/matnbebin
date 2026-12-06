import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/enums.dart';
import '../../domain/repositories/repositories.dart';

/// Stores API keys and future backend tokens exclusively in OS secure vaults.
class SecureKeyVault implements SecretKeyRepository {
  SecureKeyVault({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  static const _backendTokenKey = 'matnbebin_managed_backend_token';

  String _keyFor(ProviderType provider) => 'matnbebin_api_key_${provider.name}';

  @override
  Future<void> saveApiKey(ProviderType provider, String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await deleteApiKey(provider);
      return;
    }
    await _storage.write(key: _keyFor(provider), value: trimmed);
  }

  @override
  Future<String?> readApiKey(ProviderType provider) {
    return _storage.read(key: _keyFor(provider));
  }

  @override
  Future<void> deleteApiKey(ProviderType provider) {
    return _storage.delete(key: _keyFor(provider));
  }

  @override
  Future<bool> hasApiKey(ProviderType provider) async {
    final val = await readApiKey(provider);
    return val != null && val.trim().isNotEmpty;
  }

  @override
  Future<void> saveManagedBackendToken(String token) {
    return _storage.write(key: _backendTokenKey, value: token.trim());
  }

  @override
  Future<String?> readManagedBackendToken() {
    return _storage.read(key: _backendTokenKey);
  }

  @override
  Future<void> deleteManagedBackendToken() {
    return _storage.delete(key: _backendTokenKey);
  }
}
