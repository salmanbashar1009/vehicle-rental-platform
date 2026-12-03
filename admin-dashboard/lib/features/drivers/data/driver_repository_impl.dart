import '../../../core/error/failures.dart';
import '../../../core/network/dio_client.dart';
import '../domain/driver_entity.dart';

/// Dio-backed driver repository.
class DriverRepositoryImpl implements DriverRepository {
  DriverRepositoryImpl(this._api);
  final ApiClient _api;

  DriverEntity _map(Map<String, dynamic> j) => DriverEntity(
    id: j['id'] as String,
    fullName: j['full_name'] as String,
    phone: j['phone'] as String?,
    licenceNumber: j['licence_number'] as String,
    licenceExpiry: DateTime.parse(j['licence_expiry'] as String),
    availabilityStatus: j['availability_status'] as String,
  );

  @override
  Future<Result<List<DriverEntity>>> listDrivers() async {
    try {
      final res = await _api.raw.get<Map<String, dynamic>>('/drivers');
      final items = (res.data!['items'] as List<dynamic>? ?? const [])
          .map((raw) => _map(raw as Map<String, dynamic>))
          .toList();
      return Success(items);
    } catch (e) {
      return Err(ApiClient.mapDioError(e));
    }
  }

  @override
  Future<Result<DriverEntity>> createDriver({
    required String fullName,
    String? email,
    required String phone,
    required String password,
    required String licenceNumber,
    required String licenceExpiryIso,
  }) async {
    try {
      final res = await _api.raw.post<Map<String, dynamic>>(
        '/drivers',
        data: {
          'full_name': fullName,
          if (email != null) 'email': email,
          'phone': phone,
          'password': password,
          'licence_number': licenceNumber,
          'licence_classes_json': ['sedan', 'suv', 'van'],
          'licence_expiry': licenceExpiryIso,
        },
      );
      return Success(_map(res.data!));
    } catch (e) {
      return Err(ApiClient.mapDioError(e));
    }
  }

  @override
  Future<Result<DriverEntity>> updateAvailability({
    required String driverId,
    required String availabilityStatus,
  }) async {
    try {
      final res = await _api.raw.patch<Map<String, dynamic>>(
        '/drivers/$driverId',
        data: {'availability_status': availabilityStatus},
      );
      return Success(_map(res.data!));
    } catch (e) {
      return Err(ApiClient.mapDioError(e));
    }
  }
}
