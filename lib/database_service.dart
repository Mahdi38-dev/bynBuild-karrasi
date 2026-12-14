import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';
import 'utils.dart';

/// بيانات تجريبية (4 زباين) بتتضاف مرة واحدة فقط عند أول تشغيل.
/// غيّرها إلى false قبل التسليم لصاحب الدكان.
const bool kSeedDemoData = true;

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Future<Database>? _opening;

  Future<Database> get _db async {
    try {
      return await (_opening ??= _open());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  // مجموع الدين: شال - دفع
  static const _debtSql =
      "COALESCE(SUM(CASE t.type WHEN 'debt' THEN t.amount WHEN 'pay' THEN -t.amount ELSE 0 END), 0)";

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'karrasi.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE customers(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT,
            note TEXT,
            created_at TEXT NOT NULL
          )''');
        await d.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            item TEXT,
            method TEXT,
            date TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await d.execute(
            'CREATE INDEX idx_txn_customer ON transactions(customer_id)');
        await d.execute('CREATE INDEX idx_txn_date ON transactions(date)');
        if (kSeedDemoData) await _seed(d);
      },
    );
  }

  Future<void> _seed(Database d) async {
    final now = DateTime.now();
    String day(int ago) => dateKey(now.subtract(Duration(days: ago)));
    Future<int> cust(String name) => d.insert(
        'customers', {'name': name, 'created_at': now.toIso8601String()});
    Future<void> tx(int cid, String type, int amount, int ago,
        {String? item, String? method}) async {
      await d.insert('transactions', {
        'customer_id': cid,
        'type': type,
        'amount': amount,
        'item': item,
        'method': method,
        'date': day(ago),
        'created_at': now.toIso8601String(),
      });
    }

    final ahmed = await cust('أحمد');
    final fatima = await cust('فاطمة');
    final ali = await cust('علي');
    final mohamed = await cust('محمد');

    // أحمد: 60,000 - 15,000 = 45,000
    await tx(ahmed, 'debt', 60000, 9, item: 'سكر، زيت');
    await tx(ahmed, 'pay', 15000, 0, method: 'cash');
    // فاطمة: 7,000 + 5,000 = 12,000
    await tx(fatima, 'debt', 7000, 3, item: 'رز، عدس');
    await tx(fatima, 'debt', 5000, 0, item: 'شاي');
    // علي: 20,000 - 20,000 = 0
    await tx(ali, 'debt', 20000, 6, item: 'شاي، سكر');
    await tx(ali, 'pay', 20000, 2, method: 'bankak');
    // محمد: 100,000 + 50,000 - 30,000 = 120,000
    await tx(mohamed, 'debt', 100000, 12, item: 'جاز، طحين');
    await tx(mohamed, 'pay', 30000, 4, method: 'cash');
    await tx(mohamed, 'debt', 50000, 0, item: 'زيت، سكر');
  }

  // ===== الزباين =====
  Future<List<Customer>> customers() async {
    final d = await _db;
    final rows = await d.rawQuery('''
      SELECT c.id, c.name, c.phone, c.note, $_debtSql AS debt
      FROM customers c LEFT JOIN transactions t ON t.customer_id = c.id
      GROUP BY c.id
      ORDER BY debt DESC, c.name COLLATE NOCASE''');
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> customer(int id) async {
    final d = await _db;
    final rows = await d.rawQuery('''
      SELECT c.id, c.name, c.phone, c.note, $_debtSql AS debt
      FROM customers c LEFT JOIN transactions t ON t.customer_id = c.id
      WHERE c.id = ?
      GROUP BY c.id''', [id]);
    return rows.isEmpty ? null : Customer.fromMap(rows.first);
  }

  Future<int> addCustomer(String name, String phone, String note) async {
    final d = await _db;
    return d.insert('customers', {
      'name': name.trim(),
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      'note': note.trim().isEmpty ? null : note.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// يمسح الزبون فقط لو دينه صفر
  Future<void> deleteCustomer(int id) async {
    final c = await customer(id);
    if (c == null) return;
    if (c.debt > 0) throw StateError('customer has debt');
    final d = await _db;
    await d.transaction((t) async {
      await t.delete('transactions', where: 'customer_id = ?', whereArgs: [id]);
      await t.delete('customers', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ===== العمليات =====
  Future<List<Txn>> transactions(int customerId) async {
    final d = await _db;
    final rows = await d.query('transactions',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'date DESC, id DESC');
    return rows.map(Txn.fromMap).toList();
  }

  Future<void> addTransaction(Txn t) async {
    final d = await _db;
    await d.insert('transactions', {
      'customer_id': t.customerId,
      'type': t.type == TxnType.pay ? 'pay' : 'debt',
      'amount': t.amount,
      'item': t.item,
      'method': t.method,
      'date': t.date,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ===== أرقام اليوم =====
  Future<DayStats> stats(String day) async {
    final d = await _db;
    final rows = await d.rawQuery(
        'SELECT type, COALESCE(SUM(amount), 0) AS s FROM transactions WHERE date = ? GROUP BY type',
        [day]);
    var sales = 0;
    var received = 0;
    for (final r in rows) {
      final s = (r['s'] as num).toInt();
      if (r['type'] == 'pay') {
        received = s;
      } else {
        sales = s;
      }
    }
    final t = await d.rawQuery(
        "SELECT COALESCE(SUM(CASE WHEN type = 'debt' THEN amount ELSE -amount END), 0) AS s FROM transactions");
    return DayStats(
        sales: sales,
        received: received,
        totalDebt: (t.first['s'] as num).toInt());
  }

  // ===== النسخ الاحتياطي =====
  Future<Map<String, dynamic>> exportMap() async {
    final d = await _db;
    return {
      'app': 'karrasi',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'customers': await d.query('customers', orderBy: 'id'),
      'transactions': await d.query('transactions', orderBy: 'id'),
    };
  }

  /// يستبدل كل البيانات بالنسخة. لو الملف غلط بيتراجع كل شي.
  Future<void> importMap(Map<String, dynamic> data) async {
    final cs = data['customers'];
    final ts = data['transactions'];
    if (cs is! List || ts is! List) throw const FormatException('bad backup');
    final d = await _db;
    final nowIso = DateTime.now().toIso8601String();
    await d.transaction((t) async {
      await t.delete('transactions');
      await t.delete('customers');
      for (final e in cs) {
        final m = Map<String, Object?>.from(e as Map);
        await t.insert('customers', {
          'id': m['id'] as int,
          'name': m['name'] as String,
          'phone': m['phone'] as String?,
          'note': m['note'] as String?,
          'created_at': (m['created_at'] as String?) ?? nowIso,
        });
      }
      for (final e in ts) {
        final m = Map<String, Object?>.from(e as Map);
        final type = m['type'] as String;
        if (type != 'debt' && type != 'pay') {
          throw const FormatException('bad type');
        }
        final amount = (m['amount'] as num).toInt();
        if (amount <= 0) throw const FormatException('bad amount');
        final date = m['date'] as String;
        DateTime.parse(date);
        await t.insert('transactions', {
          'id': m['id'] as int,
          'customer_id': m['customer_id'] as int,
          'type': type,
          'amount': amount,
          'item': m['item'] as String?,
          'method': m['method'] as String?,
          'date': date,
          'created_at': (m['created_at'] as String?) ?? nowIso,
        });
      }
    });
  }
}
