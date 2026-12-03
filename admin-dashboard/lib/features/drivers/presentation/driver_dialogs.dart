import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'drivers_page.dart';

/// Modal dialog for onboarding a chauffeur account + licence profile (`POST /drivers`).
Future<void> showOnboardDriverDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final pwCtrl = TextEditingController();
  final licenceCtrl = TextEditingController();
  final expiryCtrl = TextEditingController(text: '2027-12-31');

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Onboard Chauffeur'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email (Optional)')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
              const SizedBox(height: 8),
              TextField(
                controller: pwCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Initial Password (min 10 chars)'),
              ),
              const SizedBox(height: 8),
              TextField(controller: licenceCtrl, decoration: const InputDecoration(labelText: 'Licence Number')),
              const SizedBox(height: 8),
              TextField(controller: expiryCtrl, decoration: const InputDecoration(labelText: 'Licence Expiry (YYYY-MM-DD)')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create Driver')),
      ],
    ),
  );

  if (ok == true && context.mounted) {
    await context.read<DriverCubit>().onboard(
      fullName: nameCtrl.text.trim(),
      email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
      phone: phoneCtrl.text.trim(),
      password: pwCtrl.text,
      licenceNumber: licenceCtrl.text.trim(),
      licenceExpiryIso: expiryCtrl.text.trim(),
    );
  }
}
