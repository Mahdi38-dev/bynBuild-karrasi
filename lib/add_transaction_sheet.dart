import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'customers_screen.dart';
import 'models.dart';
import 'providers.dart';
import 'utils.dart';

/// الشاشة 4: تسجيل عملية (شال / دفع) كنافذة سفلية
Future<void> showAddTransactionSheet(
  BuildContext context, {
  required TxnType type,
  Customer? customer,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => AddTransactionSheet(type: type, customer: customer),
  );
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  final TxnType type;
  final Customer? customer;
  const AddTransactionSheet({super.key, required this.type, this.customer});

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late TxnType _type = widget.type;
  Customer? _customer;
  final _amount = TextEditingController();
  final _item = TextEditingController();
  String _method = 'cash';
  late DateTime _date;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _amount.dispose();
    _item.dispose();
    super.dispose();
  }

  void _fail(String m) {
    if (!mounted) return;
    setState(() {
      _error = m;
      _saving = false;
    });
  }

  Future<void> _pickCustomer() async {
    final List<Customer> list;
    try {
      list = await ref.read(customersProvider.future);
    } catch (_) {
      _fail('ما قدرت أقرأ الزباين');
      return;
    }
    if (!mounted) return;
    final id = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('اختار الزبون',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.person_add, color: kPrimary),
              title: const Text('زبون جديد',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: kPrimary)),
              onTap: () => Navigator.pop(ctx, -1),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: debtTint(c.debt),
                      child: Text(avatarLetter(c.name),
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: debtColor(c.debt))),
                    ),
                    title: Text(c.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    trailing: Text(fmt(c.debt),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: debtColor(c.debt))),
                    onTap: () => Navigator.pop(ctx, c.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (id == null || !mounted) return;
    if (id == -1) {
      final c = await showAddCustomerDialog(context, ref);
      if (c != null && mounted) setState(() => _customer = c);
      return;
    }
    setState(() {
      _customer = list.firstWhere((c) => c.id == id);
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _save() async {
    final c = _customer;
    final amount = parseAmount(_amount.text);
    if (c == null) {
      _fail('اختار الزبون أول');
      return;
    }
    if (amount <= 0) {
      _fail('اكتب المبلغ');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final db = ref.read(dbProvider);
      if (_type == TxnType.pay) {
        final fresh = await db.customer(c.id);
        final debt = fresh?.debt ?? 0;
        if (amount > debt) {
          _fail(
              'المبلغ أكبر من دين ${c.name} (${fmtMoney(debt)}). الدين ما بنزل تحت الصفر.');
          return;
        }
      }
      final item = _item.text.trim();
      await db.addTransaction(Txn(
        customerId: c.id,
        type: _type,
        amount: amount,
        item: _type == TxnType.debt && item.isNotEmpty ? item : null,
        method: _type == TxnType.pay ? _method : null,
        date: dateKey(_date),
      ));
      refreshData(ref);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: Text(
            _type == TxnType.debt ? 'تم تسجيل الشيلة' : 'تم تسجيل الدفعة',
            style: const TextStyle(fontSize: 16)),
        backgroundColor: kPrimary,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (_) {
      _fail('صار خطأ وما اتحفظت العملية، حاول تاني');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDebt = _type == TxnType.debt;
    final c = _customer;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('تسجيل عملية',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: _Pill(
                      label: 'شال',
                      selected: isDebt,
                      onTap: () => setState(() => _type = TxnType.debt))),
              const SizedBox(width: 12),
              Expanded(
                  child: _Pill(
                      label: 'دفع',
                      selected: !isDebt,
                      onTap: () => setState(() => _type = TxnType.pay))),
            ]),
            const SizedBox(height: 14),
            _Field(
              onTap: _pickCustomer,
              icon: Icons.person_outline,
              text: c?.name ?? 'اختار الزبون',
              bold: c != null,
              trailing: c == null
                  ? null
                  : Text(fmt(c.debt),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: debtColor(c.debt))),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 34, fontWeight: FontWeight.bold, color: kPrimary),
              decoration: inputDec('المبلغ (جنيه)', hint: '0'),
            ),
            const SizedBox(height: 14),
            if (isDebt)
              TextField(
                controller: _item,
                textInputAction: TextInputAction.done,
                style: const TextStyle(fontSize: 18),
                decoration: inputDec('الحاجات (سكر، زيت...)'),
              )
            else
              Row(children: [
                for (final m in const ['cash', 'bankak', 'other']) ...[
                  Expanded(
                      child: _Pill(
                          label: methodLabel(m),
                          selected: _method == m,
                          onTap: () => setState(() => _method = m))),
                  if (m != 'other') const SizedBox(width: 8),
                ],
              ]),
            const SizedBox(height: 14),
            _Field(
              onTap: _pickDate,
              icon: Icons.calendar_today_outlined,
              text: 'التاريخ: ${dayLabel(dateKey(_date), year: true)}',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(
                      color: kRed, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: filledStyle(),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: Colors.white))
                  : const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Pill(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? kPrimary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kPrimary, width: 2),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : kPrimary)),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final String text;
  final bool bold;
  final Widget? trailing;
  const _Field({
    required this.onTap,
    required this.icon,
    required this.text,
    this.bold = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD5D5D5)),
        ),
        child: Row(children: [
          Icon(icon, color: kGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ),
          if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
          const Icon(Icons.arrow_drop_down, color: kGrey),
        ]),
      ),
    );
  }
}
