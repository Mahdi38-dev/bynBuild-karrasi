import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_transaction_sheet.dart';
import 'models.dart';
import 'providers.dart';
import 'utils.dart';

/// الشاشة 3: صفحة الزبون
class CustomerDetailScreen extends ConsumerWidget {
  final int customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cAsync = ref.watch(customerProvider(customerId));
    final tAsync = ref.watch(txnsProvider(customerId));
    final c = cAsync.valueOrNull;

    return Scaffold(
      appBar: kAppBar(
        c?.name ?? 'صفحة الزبون',
        actions: [
          if (c != null)
            IconButton(
              tooltip: 'مسح الزبون',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, c),
            ),
        ],
      ),
      body: cAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            ErrorBox(onRetry: () => ref.invalidate(customerProvider(customerId))),
        data: (cust) {
          if (cust == null) {
            return const Center(
                child: Text('الزبون ما موجود', style: TextStyle(fontSize: 18)));
          }
          return tAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                ErrorBox(onRetry: () => ref.invalidate(txnsProvider(customerId))),
            data: (txns) => ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: txns.isEmpty ? 2 : txns.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return _Header(
                      customer: cust, onRemind: () => _remind(context, ref, cust));
                }
                if (txns.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('ما في عمليات لسه',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, color: kGrey)),
                  );
                }
                return _TxnTile(txn: txns[i - 1]);
              },
            ),
          );
        },
      ),
      bottomNavigationBar: c == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(children: [
                  Expanded(
                    child: FilledButton(
                      style: filledStyle(),
                      onPressed: () => showAddTransactionSheet(context,
                          type: TxnType.debt, customer: c),
                      child: const Text('شال'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      style: outlineStyle(),
                      onPressed: () => showAddTransactionSheet(context,
                          type: TxnType.pay, customer: c),
                      child: const Text('دفع'),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }

  Future<void> _remind(BuildContext context, WidgetRef ref, Customer c) async {
    if (c.debt <= 0) {
      toast(context, 'الزبون ده ما عليه دين');
      return;
    }
    try {
      final txns = await ref.read(dbProvider).transactions(c.id);
      final last = txns.take(3).map(_describe).join(' - ');
      final msg =
          'السلام عليكم يا ${c.name}، دينك عند $kShopName بقى ${fmt(c.debt)} جنيه. التفاصيل: $last. شكرا ليك';
      final ok = await openWhatsApp(c.phone, msg);
      if (!ok && context.mounted) {
        toast(context, 'ما قدرت أفتح واتساب. تأكد إنه منزّل في تلفونك',
            error: true);
      }
    } catch (_) {
      if (context.mounted) toast(context, 'صار خطأ، حاول تاني', error: true);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Customer c) async {
    if (c.debt > 0) {
      toast(context, 'ما بتقدر تمسح زبون عليه دين', error: true);
      return;
    }
    final ok = await confirmDialog(context,
        title: 'مسح الزبون؟',
        body: 'بيتمسح ${c.name} مع كل عملياته.',
        okLabel: 'امسح');
    if (!ok) return;
    try {
      await ref.read(dbProvider).deleteCustomer(c.id);
      if (context.mounted) Navigator.pop(context);
      refreshData(ref);
    } catch (_) {
      if (context.mounted) toast(context, 'ما قدرت أمسح الزبون', error: true);
    }
  }
}

String _describe(Txn t) {
  final isDebt = t.type == TxnType.debt;
  final hasItem = isDebt && t.item != null && t.item!.isNotEmpty;
  return '${isDebt ? 'شال' : 'دفع'} ${fmt(t.amount)}${hasItem ? ' (${t.item})' : ''} في ${dayLabel(t.date)}';
}

class _Header extends StatelessWidget {
  final Customer customer;
  final VoidCallback onRemind;
  const _Header({required this.customer, required this.onRemind});

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final color = c.debt > 0 ? kRed : kPrimary;
    return AppCard(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(c.name,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          if (c.phone != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.phone, size: 18, color: kGrey),
              const SizedBox(width: 6),
              Text(c.phone!,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 16, color: kGrey)),
            ]),
          ],
          if (c.note != null) ...[
            const SizedBox(height: 4),
            Text(c.note!, style: const TextStyle(fontSize: 15, color: kGrey)),
          ],
          const Divider(height: 28),
          const Text('إجمالي الدين',
              style: TextStyle(fontSize: 15, color: kGrey)),
          Text(fmtMoney(c.debt),
              style: TextStyle(
                  fontSize: 38, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: outlineStyle(),
            onPressed: onRemind,
            icon: const Icon(Icons.chat_rounded),
            label: const Text('أرسل تذكير واتساب'),
          ),
        ],
      ),
    );
  }
}

class _TxnTile extends StatelessWidget {
  final Txn txn;
  const _TxnTile({required this.txn});

  @override
  Widget build(BuildContext context) {
    final isDebt = txn.type == TxnType.debt;
    final color = isDebt ? kRed : kPrimary;
    final title = isDebt
        ? ((txn.item == null || txn.item!.isEmpty) ? 'شال' : txn.item!)
        : 'دفع - ${methodLabel(txn.method)}';
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: isDebt ? kRedLight : kGreenLight,
            child: Icon(isDebt ? Icons.arrow_upward : Icons.arrow_downward,
                color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                Text(dayLabel(txn.date, year: true),
                    style: const TextStyle(fontSize: 14, color: kGrey)),
              ],
            ),
          ),
          Text('${isDebt ? '+' : '-'}${fmt(txn.amount)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 19, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
