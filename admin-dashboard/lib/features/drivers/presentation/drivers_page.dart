import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../bookings/presentation/booking_bloc.dart';
import '../domain/driver_entity.dart';
import 'driver_dialogs.dart';

export '../data/driver_repository_impl.dart';

/// Manages Driver directory state.
class DriverCubit extends Cubit<({ViewStatus status, List<DriverEntity> items, Failure? failure})> {
  DriverCubit(this._repo) : super((status: ViewStatus.initial, items: const [], failure: null));
  final DriverRepository _repo;

  Future<void> load() async {
    emit((status: ViewStatus.loading, items: state.items, failure: null));
    final res = await _repo.listDrivers();
    res.when(
      ok: (list) => emit((
        status: list.isEmpty ? ViewStatus.empty : ViewStatus.loaded,
        items: list,
        failure: null,
      )),
      err: (f) => emit((status: ViewStatus.failure, items: const [], failure: f)),
    );
  }

  Future<void> onboard({
    required String fullName,
    String? email,
    required String phone,
    required String password,
    required String licenceNumber,
    required String licenceExpiryIso,
  }) async {
    final res = await _repo.createDriver(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      licenceNumber: licenceNumber,
      licenceExpiryIso: licenceExpiryIso,
    );
    await res.when(
      ok: (_) => load(),
      err: (f) async => emit((status: state.status, items: state.items, failure: f)),
    );
  }

  Future<void> updateStatus(String driverId, String nextStatus) async {
    final res = await _repo.updateAvailability(driverId: driverId, availabilityStatus: nextStatus);
    await res.when(
      ok: (_) => load(),
      err: (f) async => emit((status: state.status, items: state.items, failure: f)),
    );
  }
}

/// Drivers Management desktop page.
class DriversPage extends StatefulWidget {
  const DriversPage({super.key});

  @override
  State<DriversPage> createState() => _DriversPageState();
}

class _DriversPageState extends State<DriversPage> {
  @override
  void initState() {
    super.initState();
    context.read<DriverCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('Driver Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showOnboardDriverDialog(context),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Onboard Driver'),
              ),
              const SizedBox(width: 8),
              IconButton(onPressed: () => context.read<DriverCubit>().load(), icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: BlocBuilder<DriverCubit, ({ViewStatus status, List<DriverEntity> items, Failure? failure})>(
              builder: (context, state) {
                if (state.status == ViewStatus.loading) return const Center(child: CircularProgressIndicator());
                if (state.status == ViewStatus.failure) {
                  return ErrorStateView(
                    message: state.failure?.message ?? 'Failed to load drivers.',
                    onRetry: () => context.read<DriverCubit>().load(),
                  );
                }
                if (state.status == ViewStatus.empty) {
                  return EmptyStateView(
                    title: 'No drivers found',
                    message: 'Onboard chauffeurs to assign them to confirmed bookings.',
                    actionLabel: 'Onboard Driver',
                    onAction: () => showOnboardDriverDialog(context),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.failure != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(state.failure!.message, style: const TextStyle(color: Colors.red)),
                      ),
                    Expanded(
                      child: Card(
                        child: SingleChildScrollView(
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Chauffeur')),
                              DataColumn(label: Text('Phone')),
                              DataColumn(label: Text('Licence #')),
                              DataColumn(label: Text('Expiry')),
                              DataColumn(label: Text('Availability')),
                              DataColumn(label: Text('Update')),
                            ],
                            rows: [
                              for (final d in state.items)
                                DataRow(
                                  cells: [
                                    DataCell(Text(d.fullName, style: const TextStyle(fontWeight: FontWeight.w700))),
                                    DataCell(Text(d.phone ?? '—')),
                                    DataCell(Text(d.licenceNumber)),
                                    DataCell(Text(d.licenceExpiry.toIso8601String().substring(0, 10))),
                                    DataCell(StatusBadge(status: d.availabilityStatus)),
                                    DataCell(
                                      PopupMenuButton<String>(
                                        onSelected: (s) => context.read<DriverCubit>().updateStatus(d.id, s),
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'available', child: Text('Available')),
                                          PopupMenuItem(value: 'on_break', child: Text('On Break')),
                                          PopupMenuItem(value: 'off_duty', child: Text('Off Duty')),
                                          PopupMenuItem(value: 'unavailable', child: Text('Unavailable')),
                                        ],
                                        child: const Icon(Icons.edit_outlined),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
