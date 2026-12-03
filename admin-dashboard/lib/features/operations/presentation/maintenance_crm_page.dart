import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../fleet/domain/vehicle_entity.dart';
import '../../fleet/presentation/fleet_bloc.dart';
import 'ops_cubit.dart';
import 'ops_dialogs.dart';

/// Fleet maintenance schedules, expiry scanner, Corporate CRM, and public inquiries (`ADM-501`).
class MaintenanceCrmPage extends StatefulWidget {
  const MaintenanceCrmPage({super.key});

  @override
  State<MaintenanceCrmPage> createState() => _MaintenanceCrmPageState();
}

class _MaintenanceCrmPageState extends State<MaintenanceCrmPage> {
  @override
  void initState() {
    super.initState();
    context.read<OpsCubit>().loadAll();
  }

  @override
  Widget build(BuildContext context) {
    List<VehicleEntity> vehicles = const [];
    try {
      vehicles = context.watch<FleetBloc>().state.items;
    } catch (_) {}

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance & Corporate CRM'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => context.read<OpsCubit>().runExpiryScan(),
            icon: const Icon(Icons.notifications_paused_outlined),
            label: const Text('Scan Expiries'),
          ),
          const SizedBox(width: 8),
          IconButton(onPressed: () => context.read<OpsCubit>().loadAll(), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: BlocBuilder<OpsCubit, OpsState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => showScheduleMaintenanceDialog(context, vehicles),
                    icon: const Icon(Icons.build_outlined),
                    label: const Text('Schedule Maint.'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => showCreateCorporateDialog(context),
                    icon: const Icon(Icons.business_outlined),
                    label: const Text('Add Corporate'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(state.error!, style: const TextStyle(color: Colors.red)),
                ),
              if (state.lastScanSummary != null)
                Card(
                  color: const Color(0xFFD1FAE5),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Expiry Scan Complete — ${state.lastScanSummary}'),
                  ),
                ),
              Text('Vehicle Maintenance Schedules (${state.maintenance.length})', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (state.maintenance.isEmpty)
                const EmptyStateView(title: 'No Maintenance Scheduled', message: 'Preventive and repair locks appear here.')
              else
                for (final m in state.maintenance)
                  Card(
                    child: ListTile(
                      leading: StatusBadge(status: m['status'].toString()),
                      title: Text('${m['maint_type'].toString().toUpperCase()} — ${m['description']}'),
                      subtitle: Text('Start: ${m['scheduled_start']}'),
                    ),
                  ),
              const SizedBox(height: 20),
              Text(
                'Corporate Accounts (${state.corporate.length}) & CRM Customers (${state.crmCustomers.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final c in state.corporate)
                Card(
                  child: ListTile(
                    title: Text(c['company_name'].toString()),
                    subtitle: Text('Billing: ${c['billing_cycle']} • Discount: ${c['negotiated_discount_bps']} bps'),
                    trailing: StatusBadge(status: c['is_active'] == true ? 'available' : 'offline'),
                  ),
                ),
              for (final cust in state.crmCustomers)
                Card(
                  child: ListTile(
                    title: Text('${cust['full_name']} (${cust['customer_type']})'),
                    subtitle: Text('${cust['email'] ?? cust['phone'] ?? ''} • Bookings: ${cust['total_bookings']}'),
                    trailing: TextButton(
                      onPressed: () => showLogCommsDialog(context, cust['id'].toString(), cust['full_name'].toString()),
                      child: const Text('Log Note'),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Text('Website Inquiries (${state.inquiries.length})', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final inq in state.inquiries)
                Card(
                  child: ListTile(
                    leading: StatusBadge(status: inq['status'].toString()),
                    title: Text('${inq['subject']} — ${inq['full_name']}'),
                    subtitle: Text('${inq['email']} • ${inq['message']}'),
                    trailing: inq['status'] != 'resolved'
                        ? TextButton(
                            onPressed: () => context.read<OpsCubit>().resolveInquiry(inq['id'].toString(), 'resolved'),
                            child: const Text('Resolve'),
                          )
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
