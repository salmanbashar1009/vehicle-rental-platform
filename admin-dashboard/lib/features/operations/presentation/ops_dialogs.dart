import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../fleet/domain/vehicle_entity.dart';
import 'ops_cubit.dart';

/// Opens modal to schedule vehicle maintenance (`POST /maintenance`).
Future<void> showScheduleMaintenanceDialog(
  BuildContext context,
  List<VehicleEntity> vehicles,
) async {
  if (vehicles.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Load or register a fleet vehicle first.')),
    );
    return;
  }
  String vehicleId = vehicles.first.id;
  String maintType = 'preventive';
  final descCtrl = TextEditingController();
  final startCtrl = TextEditingController(text: '2026-12-28T09:00:00Z');
  final endCtrl = TextEditingController(text: '2026-12-28T13:00:00Z');

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: const Text('Schedule Maintenance'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: vehicleId,
                  decoration: const InputDecoration(labelText: 'Vehicle'),
                  items: [
                    for (final v in vehicles)
                      DropdownMenuItem(value: v.id, child: Text('${v.plateNumber} — ${v.name}')),
                  ],
                  onChanged: (v) => setDlg(() => vehicleId = v ?? vehicleId),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: maintType,
                  decoration: const InputDecoration(labelText: 'Maintenance Type'),
                  items: const [
                    DropdownMenuItem(value: 'preventive', child: Text('Preventive')),
                    DropdownMenuItem(value: 'oil_change', child: Text('Oil Change')),
                    DropdownMenuItem(value: 'tyre', child: Text('Tyre Service')),
                    DropdownMenuItem(value: 'repair', child: Text('Repair')),
                    DropdownMenuItem(value: 'inspection', child: Text('Inspection')),
                  ],
                  onChanged: (v) => setDlg(() => maintType = v ?? 'preventive'),
                ),
                const SizedBox(height: 8),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 8),
                TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Start (UTC ISO)')),
                const SizedBox(height: 8),
                TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'End (UTC ISO)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Schedule')),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) {
    await context.read<OpsCubit>().scheduleMaintenance(
      vehicleId: vehicleId,
      maintType: maintType,
      description: descCtrl.text.trim(),
      startIso: startCtrl.text.trim(),
      endIso: endCtrl.text.trim(),
    );
  }
}

/// Opens modal to create a B2B corporate account (`POST /corporate/accounts`).
Future<void> showCreateCorporateDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final discCtrl = TextEditingController(text: '500');
  String cycle = 'monthly';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: const Text('Create Corporate Account'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Company Name')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: cycle,
                decoration: const InputDecoration(labelText: 'Billing Cycle'),
                items: const [
                  DropdownMenuItem(value: 'per_trip', child: Text('Per Trip')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                ],
                onChanged: (v) => setDlg(() => cycle = v ?? 'monthly'),
              ),
              const SizedBox(height: 8),
              TextField(controller: discCtrl, decoration: const InputDecoration(labelText: 'Discount (basis points)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) {
    await context.read<OpsCubit>().createCorporateAccount(
      companyName: nameCtrl.text.trim(),
      billingCycle: cycle,
      discountBps: int.tryParse(discCtrl.text.trim()) ?? 0,
    );
  }
}

/// Opens modal to log a CRM customer communication note (`POST /crm/customers/{id}/comms`).
Future<void> showLogCommsDialog(BuildContext context, String customerId, String customerName) async {
  String channel = 'note';
  final summaryCtrl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: Text('Log CRM Note — $customerName'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: channel,
                decoration: const InputDecoration(labelText: 'Channel'),
                items: const [
                  DropdownMenuItem(value: 'note', child: Text('Internal Note')),
                  DropdownMenuItem(value: 'call', child: Text('Phone Call')),
                  DropdownMenuItem(value: 'email', child: Text('Email')),
                  DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp')),
                ],
                onChanged: (v) => setDlg(() => channel = v ?? 'note'),
              ),
              const SizedBox(height: 8),
              TextField(controller: summaryCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Summary')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Note')),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted && summaryCtrl.text.trim().length >= 2) {
    await context.read<OpsCubit>().addCustomerComm(customerId, channel, summaryCtrl.text.trim());
  }
}
