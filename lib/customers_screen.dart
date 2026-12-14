import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'customer_detail_screen.dart';
import 'models.dart';
import 'providers.dart';
import 'utils.dart';

/// الشاشة 2: الزباين
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Customer> _filter(List<Customer> all) {
    final q = latinDigits(_q.trim()).toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((c) =>
            c.name.toLowerCase().contains(q) ||
            latinDigits(c.phone ?? '').contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(customersProvider);
    return Scaffold(
      appBar: kAppBar('الزباين'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('زبون جديد',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        onPressed: () async {
          final c = await showAddCustomerDialog(context, ref);
          if (c != null && mounted) toast(context, 'تمت إضافة ${c.name}');
        },
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              decoration: inputDec('دوّر بالاسم أو الرقم', icon: Icons.search)
                  .copyWith(
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  ErrorBox(onRetry: () => ref.invalidate(customersProvider)),
              data: (all) {
                final list = _filter(all);
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        all.isEmpty
                            ? 'ما في زباين لسه. اضغط "زبون جديد" عشان تبدأ.'
                            : 'ما لقيت زبون بالاسم ده',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, color: kGrey),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(top: 6, bottom: 96),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _CustomerTile(customer: list[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final Customer customer;
  const _CustomerTile({required this.customer});

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final color = debtColor(c.debt);
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => CustomerDetailScreen(customerId: c.id)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: debtTint(c.debt),
            child: Text(avatarLetter(c.name),
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                if (c.phone != null)
                  Text(c.phone!,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 14, color: kGrey)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fmt(c.debt),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold, color: color)),
              Text(c.debt > 0 ? 'جنيه' : 'خالص',
                  style: const TextStyle(fontSize: 13, color: kGrey)),
            ],
          ),
        ],
      ),
    );
  }
}

/// يفتح نافذة زبون جديد، يحفظه، ويرجع الزبون (أو null لو أُلغي)
Future<Customer?> showAddCustomerDialog(
    BuildContext context, WidgetRef ref) async {
  final res = await showDialog<List<String>>(
    context: context,
    builder: (_) => const _AddCustomerDialog(),
  );
  if (res == null) return null;
  final db = ref.read(dbProvider);
  final id = await db.addCustomer(res[0], res[1], res[2]);
  refreshData(ref);
  return db.customer(id);
}

class _AddCustomerDialog extends StatefulWidget {
  const _AddCustomerDialog();

  @override
  State<_AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<_AddCustomerDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      setState(() => _err = 'اكتب اسم الزبون');
      return;
    }
    Navigator.pop(
        context, [_name.text.trim(), _phone.text.trim(), _note.text.trim()]);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('زبون جديد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: inputDec('الاسم *').copyWith(errorText: _err),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: inputDec('رقم التلفون (اختياري)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: inputDec('ملاحظة (اختياري)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}
