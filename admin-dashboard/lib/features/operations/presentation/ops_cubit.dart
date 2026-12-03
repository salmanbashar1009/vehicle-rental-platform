import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/dio_client.dart';

class OpsState extends Equatable {
  const OpsState({
    this.maintenance = const [],
    this.corporate = const [],
    this.crmCustomers = const [],
    this.inquiries = const [],
    this.reviews = const [],
    this.opsReport,
    this.lastScanSummary,
    this.loading = false,
    this.error,
  });

  final List<Map<String, dynamic>> maintenance;
  final List<Map<String, dynamic>> corporate;
  final List<Map<String, dynamic>> crmCustomers;
  final List<Map<String, dynamic>> inquiries;
  final List<Map<String, dynamic>> reviews;
  final Map<String, dynamic>? opsReport;
  final String? lastScanSummary;
  final bool loading;
  final String? error;

  OpsState copyWith({
    List<Map<String, dynamic>>? maintenance,
    List<Map<String, dynamic>>? corporate,
    List<Map<String, dynamic>>? crmCustomers,
    List<Map<String, dynamic>>? inquiries,
    List<Map<String, dynamic>>? reviews,
    Map<String, dynamic>? opsReport,
    String? lastScanSummary,
    bool? loading,
    String? error,
  }) => OpsState(
    maintenance: maintenance ?? this.maintenance,
    corporate: corporate ?? this.corporate,
    crmCustomers: crmCustomers ?? this.crmCustomers,
    inquiries: inquiries ?? this.inquiries,
    reviews: reviews ?? this.reviews,
    opsReport: opsReport ?? this.opsReport,
    lastScanSummary: lastScanSummary,
    loading: loading ?? this.loading,
    error: error,
  );

  @override
  List<Object?> get props => [
    maintenance,
    corporate,
    crmCustomers,
    inquiries,
    reviews,
    opsReport,
    lastScanSummary,
    loading,
    error,
  ];
}

class OpsCubit extends Cubit<OpsState> {
  OpsCubit(this._api) : super(const OpsState());

  final ApiClient _api;

  Future<void> loadAll() async {
    emit(state.copyWith(loading: true));
    try {
      final maint = await _api.raw.get<List<dynamic>>('/maintenance');
      final corp = await _api.raw.get<List<dynamic>>('/corporate/accounts');
      final crm = await _api.raw.get<List<dynamic>>('/crm/customers');
      final rep = await _api.raw.get<Map<String, dynamic>>('/reports/operations');
      final revs = await _api.raw.get<List<dynamic>>('/reviews');
      List<Map<String, dynamic>> inqs = state.inquiries;
      try {
        final inqRes = await _api.raw.get<List<dynamic>>('/crm/inquiries');
        inqs = (inqRes.data ?? const []).cast<Map<String, dynamic>>();
      } catch (_) {}
      emit(
        OpsState(
          maintenance: (maint.data ?? const []).cast<Map<String, dynamic>>(),
          corporate: (corp.data ?? const []).cast<Map<String, dynamic>>(),
          crmCustomers: (crm.data ?? const []).cast<Map<String, dynamic>>(),
          inquiries: inqs,
          opsReport: rep.data,
          reviews: (revs.data ?? const []).cast<Map<String, dynamic>>(),
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> runExpiryScan() async {
    try {
      final res = await _api.raw.post<Map<String, dynamic>>('/maintenance/expiry-scan');
      final d = res.data ?? const {};
      emit(
        state.copyWith(
          lastScanSummary:
              'Doc alerts: ${d['doc_alerts_created'] ?? 0}, Licence alerts: ${d['licence_alerts_created'] ?? 0}',
        ),
      );
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> scheduleMaintenance({
    required String vehicleId,
    required String maintType,
    required String description,
    required String startIso,
    required String endIso,
  }) async {
    try {
      await _api.raw.post<void>(
        '/maintenance',
        data: {
          'vehicle_id': vehicleId,
          'maint_type': maintType,
          'description': description,
          'scheduled_start': startIso,
          'scheduled_end': endIso,
        },
      );
      await loadAll();
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> createCorporateAccount({
    required String companyName,
    required String billingCycle,
    required int discountBps,
  }) async {
    try {
      await _api.raw.post<void>(
        '/corporate/accounts',
        data: {
          'company_name': companyName,
          'billing_cycle': billingCycle,
          'negotiated_discount_bps': discountBps,
        },
      );
      await loadAll();
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> addCustomerComm(String customerId, String channel, String summary) async {
    try {
      await _api.raw.post<void>(
        '/crm/customers/$customerId/comms',
        data: {'channel': channel, 'summary': summary},
      );
      await loadAll();
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> resolveInquiry(String inquiryId, String status) async {
    try {
      await _api.raw.patch<void>('/crm/inquiries/$inquiryId', data: {'status': status});
      await loadAll();
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }

  Future<void> moderateReview(String reviewId, String status) async {
    try {
      await _api.raw.patch<void>(
        '/reviews/$reviewId/moderate',
        data: {'moderation_status': status},
      );
      await loadAll();
    } catch (e) {
      emit(state.copyWith(error: ApiClient.mapDioError(e).message));
    }
  }
}
