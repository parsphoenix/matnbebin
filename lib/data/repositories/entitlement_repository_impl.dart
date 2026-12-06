import 'package:dio/dio.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/repositories/repositories.dart';

/// Entitlement repository supporting v1 BYOK/On-Device and Phase 2 Managed Backend.
class EntitlementRepositoryImpl implements EntitlementRepository {
  EntitlementRepositoryImpl({
    required this.secretKeys,
    required this.providerConfigs,
    required this.dio,
  });

  final SecretKeyRepository secretKeys;
  final ProviderConfigRepository providerConfigs;
  final Dio dio;

  @override
  Future<SubscriptionEntitlement> getCurrentEntitlement({
    required bool isOnDevice,
  }) async {
    if (isOnDevice) {
      return SubscriptionEntitlement.byokOrLocal(isOnDevice: true);
    }
    final configs = await providerConfigs.loadAll();
    final gateway = configs[ProviderType.customGateway];
    final token = await secretKeys.readManagedBackendToken();

    if (gateway != null &&
        gateway.authMode == ProviderAuthMode.managedBackendToken &&
        token != null &&
        token.isNotEmpty &&
        !gateway.endpointUrl.contains('matnbebin.example')) {
      try {
        final base = gateway.endpointUrl.replaceAll(RegExp(r'/$'), '');
        final response = await dio.get<Map<String, dynamic>>(
          '$base/entitlements',
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
              'X-API-Version': '1',
            },
          ),
        );
        if (response.statusCode == 200 && response.data != null) {
          final d = response.data!;
          return SubscriptionEntitlement(
            planId: d['planId'] as String? ?? 'managed_pro',
            isManagedGatewayActive: true,
            isByok: false,
            remainingMinutes: (d['remainingMinutes'] as num?)?.toDouble(),
            monthlyQuotaMinutes:
                (d['monthlyQuotaMinutes'] as num?)?.toDouble(),
            expiresAt: d['expiresAt'] is String
                ? DateTime.tryParse(d['expiresAt'] as String)
                : null,
          );
        }
      } catch (_) {
        // Fall through cleanly if gateway endpoint is unreachable.
      }
    }

    return SubscriptionEntitlement.byokOrLocal(isOnDevice: false);
  }
}
