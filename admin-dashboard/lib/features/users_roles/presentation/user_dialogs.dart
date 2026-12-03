import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'users_roles_page.dart';

const _staffRoles = [
  'owner',
  'booking_manager',
  'fleet_manager',
  'dispatcher',
  'accountant',
  'customer_support',
];

/// Modal dialog to create a staff user (`POST /users`) with least-privilege RBAC role.
Future<void> showCreateStaffUserDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final pwCtrl = TextEditingController();
  String roleSlug = 'dispatcher';

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: const Text('Create Staff Account'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 8),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 8),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone (Optional)')),
                const SizedBox(height: 8),
                TextField(
                  controller: pwCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Initial Password (min 10 chars)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: roleSlug,
                  decoration: const InputDecoration(labelText: 'RBAC Role'),
                  items: [
                    for (final r in _staffRoles)
                      DropdownMenuItem(value: r, child: Text(r.replaceAll('_', ' ').toUpperCase())),
                  ],
                  onChanged: (v) => setDlg(() => roleSlug = v ?? 'dispatcher'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create User')),
        ],
      ),
    ),
  );

  if (ok == true && context.mounted) {
    await context.read<UsersCubit>().createStaffUser(
      fullName: nameCtrl.text.trim(),
      email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
      phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
      password: pwCtrl.text,
      roleSlugs: [roleSlug],
    );
  }
}
