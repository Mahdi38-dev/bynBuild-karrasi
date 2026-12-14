/// نوع العملية: شال (دين) أو دفع
enum TxnType { debt, pay }

/// الزبون مع إجمالي دينه الحالي
class Customer {
  final int id;
  final String name;
  final String? phone;
  final String? note;
  final int debt;

  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.note,
    this.debt = 0,
  });

  factory Customer.fromMap(Map<String, Object?> m) => Customer(
        id: m['id'] as int,
        name: m['name'] as String,
        phone: m['phone'] as String?,
        note: m['note'] as String?,
        debt: ((m['debt'] ?? 0) as num).toInt(),
      );
}

/// عملية على حساب زبون
class Txn {
  final int? id;
  final int customerId;
  final TxnType type;
  final int amount;
  final String? item;
  final String? method; // cash / bankak / other
  final String date; // yyyy-MM-dd

  const Txn({
    this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    this.item,
    this.method,
    required this.date,
  });

  factory Txn.fromMap(Map<String, Object?> m) => Txn(
        id: m['id'] as int,
        customerId: m['customer_id'] as int,
        type: m['type'] == 'pay' ? TxnType.pay : TxnType.debt,
        amount: (m['amount'] as num).toInt(),
        item: m['item'] as String?,
        method: m['method'] as String?,
        date: m['date'] as String,
      );
}

/// أرقام اليوم لشاشة الرئيسية
class DayStats {
  final int sales;
  final int received;
  final int totalDebt;

  const DayStats({
    required this.sales,
    required this.received,
    required this.totalDebt,
  });

  int get remaining => sales - received;
}
