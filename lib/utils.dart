import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// ===== ثوابت =====
const kShopName = 'دكان النور';
const kPrimary = Color(0xFF009664);
const kRed = Color(0xFFDC3232);
const kOrange = Color(0xFFFF8C00);
const kBg = Color(0xFFF5F5F5);
const kGreenLight = Color(0xFFDDF3EA);
const kRedLight = Color(0xFFFBE3E3);
const kOrangeLight = Color(0xFFFFEBD1);
const kGrey = Color(0xFF6B6B6B);

/// لون حالة الزبون حسب الدين
Color debtColor(int d) => d > 50000 ? kRed : (d > 0 ? kOrange : kPrimary);
Color debtTint(int d) =>
    d > 50000 ? kRedLight : (d > 0 ? kOrangeLight : kGreenLight);

// ===== الأرقام =====
String fmt(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return n < 0 ? '-${b.toString()}' : b.toString();
}

String fmtMoney(int n) => '${fmt(n)} جنيه';

/// تحويل الأرقام العربية/الفارسية إلى لاتينية
String latinDigits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(r - 0x0660 + 0x30);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(r - 0x06F0 + 0x30);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

int parseAmount(String s) =>
    int.tryParse(latinDigits(s).replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// يضيف فواصل الآلاف أثناء الكتابة
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = latinDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final text = fmt(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ===== التواريخ =====
const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String dayLabel(String key, {bool year = false}) {
  final d = DateTime.parse(key);
  final base = '${d.day} ${_months[d.month - 1]}';
  return year ? '$base ${d.year}' : base;
}

String methodLabel(String? m) {
  switch (m) {
    case 'cash':
      return 'كاش';
    case 'bankak':
      return 'بنكك';
    default:
      return 'أخرى';
  }
}

String avatarLetter(String name) {
  final t = name.trim();
  return t.isEmpty ? '?' : String.fromCharCode(t.runes.first);
}

// ===== واتساب =====
/// يحوّل الرقم لصيغة دولية (السودان 249 افتراضيًا)
String normalizePhone(String? raw) {
  var p = latinDigits(raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (p.isEmpty) return '';
  if (p.startsWith('00')) {
    p = p.substring(2);
  } else if (p.startsWith('0')) {
    p = '249${p.substring(1)}';
  } else if (p.length == 9) {
    p = '249$p';
  }
  return p;
}

/// يفتح واتساب برسالة جاهزة. لو ما في رقم بيفتح واتساب ويخلي المستخدم يختار جهة.
Future<bool> openWhatsApp(String? phone, String text) async {
  final p = normalizePhone(phone);
  final uri = Uri.parse('https://wa.me/$p?text=${Uri.encodeComponent(text)}');
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

// ===== واجهة مشتركة =====
PreferredSizeWidget kAppBar(String title, {List<Widget>? actions}) => AppBar(
      title: Text(title),
      centerTitle: true,
      backgroundColor: kPrimary,
      foregroundColor: Colors.white,
      elevation: 0,
      actions: actions,
      titleTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );

ButtonStyle filledStyle({Color color = kPrimary}) => FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      minimumSize: const Size(64, 60),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

ButtonStyle outlineStyle() => OutlinedButton.styleFrom(
      foregroundColor: kPrimary,
      backgroundColor: Colors.white,
      minimumSize: const Size(64, 60),
      side: const BorderSide(color: kPrimary, width: 2),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

InputDecoration inputDec(String label, {String? hint, IconData? icon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD5D5D5)),
      ),
    );

void toast(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontSize: 16)),
    backgroundColor: error ? kRed : kPrimary,
    behavior: SnackBarBehavior.floating,
  ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String okLabel = 'تأكيد',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(okLabel)),
      ],
    ),
  );
  return r ?? false;
}

/// كرت أبيض بحواف 15 وظل خفيف
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final EdgeInsets margin;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: Colors.white,
        elevation: 1.5,
        shadowColor: const Color(0x44000000),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;
  const ErrorBox({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('صار خطأ في قراءة البيانات',
                style: TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            FilledButton(
                style: filledStyle(),
                onPressed: onRetry,
                child: const Text('حاول تاني')),
          ],
        ),
      ),
    );
  }
}
