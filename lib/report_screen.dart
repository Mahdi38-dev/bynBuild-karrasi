import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';
import 'providers.dart';
import 'utils.dart';

String reportText(DayStats s) =>
    'تقرير $kShopName - ${dayLabel(dateKey(DateTime.now()))}: بعت بـ ${fmt(s.sales)}، استلمت ${fmt(s.received)}، باقي دين ${fmt(s.remaining)}';

/// تبويب التقرير: ملخص اليوم + النسخة الاحتياطية
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    return Scaffold(
      appBar: kAppBar('تقرير اليوم'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          stats.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator())),
            error: (e, _) =>
                ErrorBox(onRetry: () => ref.invalidate(statsProvider)),
            data: (s) {
              final text = reportText(s);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    margin: EdgeInsets.zero,
                    child: SelectableText(text,
                        style: const TextStyle(fontSize: 18, height: 1.7)),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: filledStyle(),
                    onPressed: () => _share(context, text),
                    icon: const Icon(Icons.send),
                    label: const Text('أرسل التقرير على واتساب'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          AppCard(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('النسخة الاحتياطية',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text(
                    'احفظ بياناتك عشان ما تضيع لو التلفون ضاع أو اتبدل. اختار "حفظ في الملفات" أو ابعتها لنفسك.',
                    style: TextStyle(fontSize: 15, color: kGrey, height: 1.5)),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: outlineStyle(),
                  onPressed: () => _export(context, ref),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('حفظ نسخة احتياطية'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: outlineStyle(),
                  onPressed: () => _import(context, ref),
                  icon: const Icon(Icons.download),
                  label: const Text('استرجاع نسخة'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _share(BuildContext context, String text) async {
    final ok = await openWhatsApp(null, text);
    if (ok) return;
    try {
      await Share.share(text);
    } catch (_) {
      if (context.mounted) {
        toast(context, 'ما قدرت أرسل التقرير', error: true);
      }
    }
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final data = await ref.read(dbProvider).exportMap();
      final dir = await getTemporaryDirectory();
      final stamp = dateKey(DateTime.now());
      final file = File('${dir.path}/karrasi_backup_$stamp.json');
      await file
          .writeAsString(const JsonEncoder.withIndent('  ').convert(data));
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        text: 'نسخة كراسي الاحتياطية - $stamp',
      );
    } catch (_) {
      if (context.mounted) {
        toast(context, 'ما قدرت أحفظ النسخة', error: true);
      }
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(context,
        title: 'استرجاع نسخة؟',
        body: 'كل البيانات الحالية بتتمسح وتتبدل ببيانات النسخة.',
        okLabel: 'كمّل');
    if (!ok) return;
    try {
      final res = await FilePicker.platform
          .pickFiles(type: FileType.any, withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.single;
      final bytes = f.bytes ?? await File(f.path!).readAsBytes();
      final map = jsonDecode(utf8.decode(bytes));
      if (map is! Map) throw const FormatException('bad file');
      await ref.read(dbProvider).importMap(Map<String, dynamic>.from(map));
      refreshData(ref);
      if (context.mounted) toast(context, 'تم استرجاع النسخة');
    } catch (_) {
      if (context.mounted) {
        toast(context, 'الملف ده ما نسخة كراسي صحيحة', error: true);
      }
    }
  }
}
