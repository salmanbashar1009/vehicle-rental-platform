import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/status_badge.dart';
import '../../bookings/domain/booking_entity.dart';
import '../../bookings/presentation/booking_bloc.dart';
import 'finance_cubit.dart';

/// Booking financial breakdown, payment recording, reconciliation, and invoices card.
class BookingLedgerCard extends StatelessWidget {
  const BookingLedgerCard({
    super.key,
    required this.bookingIdCtrl,
    required this.payAmtCtrl,
    required this.state,
  });

  final TextEditingController bookingIdCtrl;
  final TextEditingController payAmtCtrl;
  final FinanceState state;

  @override
  Widget build(BuildContext context) {
    final ledger = state.bookingLedger;
    List<AdminBookingEntity> bookings = const [];
    try {
      bookings = context.watch<BookingBloc>().state.items;
    } catch (_) {}
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Booking Ledger & Invoices', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (bookings.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Quick-Select Booking Reference'),
                items: [
                  for (final b in bookings)
                    DropdownMenuItem(value: b.id, child: Text('${b.reference} (${b.status})')),
                ],
                onChanged: (id) {
                  if (id != null) {
                    bookingIdCtrl.text = id;
                    context.read<FinanceCubit>().loadBookingFinance(id);
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: bookingIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Booking UUID',
                      hintText: 'Paste booking UUID or select above',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () {
                    final id = bookingIdCtrl.text.trim();
                    if (id.isNotEmpty) context.read<FinanceCubit>().loadBookingFinance(id);
                  },
                  child: const Text('Load Ledger'),
                ),
              ],
            ),
            if (ledger != null) ...[
              const SizedBox(height: 12),
              Text(
                '${ledger.bookingReference} • Paid: ${formatMinorCurrency(ledger.paidMinor, ledger.currency)} • '
                'Outstanding: ${formatMinorCurrency(ledger.outstandingMinor, ledger.currency)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 150,
                    child: TextField(
                      controller: payAmtCtrl,
                      decoration: const InputDecoration(labelText: 'Amount (minor)'),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () {
                      final amt = int.tryParse(payAmtCtrl.text.trim()) ?? 0;
                      if (amt > 0) {
                        context.read<FinanceCubit>().recordPayment(
                          bookingId: ledger.bookingId,
                          paymentType: 'partial',
                          method: 'bank_transfer',
                          amountMinor: amt,
                          currency: ledger.currency,
                        );
                      }
                    },
                    child: const Text('Record Payment'),
                  ),
                  OutlinedButton(
                    onPressed: () => context.read<FinanceCubit>().generateInvoice(ledger.bookingId),
                    child: const Text('Issue Invoice'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final p in state.payments)
                ListTile(
                  dense: true,
                  title: Text(
                    '${p['method']} • ${formatMinorCurrency((p['amount_minor'] as num).toInt(), p['currency'].toString())}',
                  ),
                  subtitle: Text('Reconciliation: ${p['reconciliation_status']}'),
                  trailing: Wrap(
                    spacing: 6,
                    children: [
                      if (p['reconciliation_status'] == 'pending')
                        TextButton(
                          onPressed: () => context.read<FinanceCubit>().reconcilePayment(
                            p['id'].toString(),
                            ledger.bookingId,
                            'reconciled',
                          ),
                          child: const Text('Reconcile'),
                        ),
                      TextButton(
                        onPressed: () => context.read<FinanceCubit>().issueRefund(
                          paymentId: p['id'].toString(),
                          bookingId: ledger.bookingId,
                          amountMinor: (p['amount_minor'] as num).toInt(),
                          reason: 'Admin refund',
                        ),
                        child: const Text('Refund'),
                      ),
                    ],
                  ),
                ),
              for (final inv in state.invoices)
                ListTile(
                  dense: true,
                  title: Text(
                    '${inv['invoice_number']} • '
                    '${formatMinorCurrency((inv['total_minor'] as num).toInt(), inv['currency'].toString())}',
                  ),
                  trailing: StatusBadge(status: inv['status'].toString()),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
