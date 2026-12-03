import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:velofleet_driver/core/network/dio_client.dart';
import 'package:velofleet_driver/features/assignments/domain/assignment_models.dart';

/// Opens trip expense submission dialog wired to POST /finance/expenses.
Future<bool?> showSubmitExpenseDialog(
  BuildContext context,
  List<DriverAssignment> assignments,
) {
  String bookingId = assignments.first.bookingId;
  String category = 'toll';
  final amtCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  return showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: const Text('Submit Trip Expense'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: bookingId,
                decoration: const InputDecoration(labelText: 'Trip Booking'),
                items: [
                  for (final a in assignments)
                    DropdownMenuItem(value: a.bookingId, child: Text(a.bookingReference)),
                ],
                onChanged: (v) => setDlg(() => bookingId = v ?? bookingId),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'toll', child: Text('Toll')),
                  DropdownMenuItem(value: 'fuel', child: Text('Fuel')),
                  DropdownMenuItem(value: 'parking', child: Text('Parking')),
                  DropdownMenuItem(value: 'driver_allowance', child: Text('Driver Allowance')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) => setDlg(() => category = v ?? 'toll'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (minor units, e.g. 1200)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description / Receipt note'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final minor = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (minor <= 0 || descCtrl.text.trim().length < 3) return;
              try {
                await context.read<DriverDioClient>().dio.post<void>(
                  '/finance/expenses',
                  data: {
                    'booking_id': bookingId,
                    'category': category,
                    'amount_minor': minor,
                    'currency': 'USD',
                    'incurred_at': DateTime.now().toUtc().toIso8601String(),
                    'description': descCtrl.text.trim(),
                  },
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Expense failed: $e')),
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ),
  );
}
