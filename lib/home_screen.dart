import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_transaction_sheet.dart';
import 'models.dart';
import 'providers.dart';
import 'utils.dart';

/// الشاشة 1: اليوم
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    return Scaffold(
      appBar: kAppBar('كراسي - Karrasi'),
      body: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorBox(onRetry: () => ref.invalidate(statsProvider)),
        data: (s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(kShopName,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('اليوم، ${dayLabel(dateKey(DateTime.now()))}',
                style: const TextStyle(fontSize: 15, color: kGrey)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: _StatCard(
                      title: 'بعت اليوم',
                      value: s.sales,
                      color: kPrimary,
                      icon: Icons.shopping_bag_outlined)),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatCard(
                      title: 'استلمت اليوم',
                      value: s.received,
                      color: kPrimary,
                      icon: Icons.payments_outlined)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _StatCard(
                      title: 'باقي دين اليوم',
                      value: s.remaining,
                      color: s.remaining > 0 ? kOrange : kPrimary,
                      icon: Icons.hourglass_bottom)),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatCard(
                      title: 'إجمالي الديون على الناس',
                      value: s.totalDebt,
                      color: kRed,
                      icon: Icons.groups_outlined)),
            ]),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: filledStyle(),
              onPressed: () =>
                  showAddTransactionSheet(context, type: TxnType.debt),
              icon: const Icon(Icons.add),
              label: const Text('شال بالدين'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: outlineStyle(),
              onPressed: () =>
                  showAddTransactionSheet(context, type: TxnType.pay),
              icon: const Icon(Icons.payments_outlined),
              label: const Text('دفع'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 130,
      child: AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 6),
              Expanded(
                child: Text(title,
                    maxLines: 2,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: kGrey)),
              ),
            ]),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(fmt(value),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold, color: color)),
            ),
            const Text('جنيه', style: TextStyle(fontSize: 13, color: kGrey)),
          ],
        ),
      ),
    );
  }
}
