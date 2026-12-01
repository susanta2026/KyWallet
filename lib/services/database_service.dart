import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../utils/formatters.dart';

/// Lapisan akses data SQLite (offline). Saldo akun selalu diubah di dalam
/// satu transaksi database bersama pencatatan transaksinya.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'kywallet.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database d, int version) async {
    await d.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0
      )''');
    await d.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income','expense')),
        icon INTEGER NOT NULL,
        color INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )''');
    await d.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('income','expense')),
        account_id TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        amount INTEGER NOT NULL CHECK (amount > 0),
        date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id),
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )''');
    await d.execute('CREATE INDEX idx_tx_date ON transactions (date)');
    await d.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        month TEXT NOT NULL,
        category_id INTEGER,
        amount INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )''');
    await d.execute('''
      CREATE TABLE savings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('in','out')),
        amount INTEGER NOT NULL CHECK (amount > 0),
        date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        month TEXT
      )''');
    await d.execute('''
      CREATE TABLE month_closings (
        month TEXT PRIMARY KEY,
        budget INTEGER NOT NULL,
        spent INTEGER NOT NULL,
        surplus INTEGER NOT NULL,
        closed_at TEXT NOT NULL
      )''');

    await d.insert('accounts', {'id': 'cash', 'name': 'Cash', 'balance': 0});
    await d.insert('accounts', {'id': 'wallet', 'name': 'Saldo Wallet', 'balance': 0});
    await d.insert('accounts', {'id': 'bank', 'name': 'Saldo Rekening', 'balance': 0});

    // nama, indeks ikon, indeks warna
    const income = <(String, int, int)>[
      ('Gaji', 7, 5),
      ('Bonus', 10, 4),
      ('Investasi', 9, 1),
      ('Hadiah', 8, 3),
      ('Saldo Awal', 11, 2),
      ('Lainnya', 23, 7),
    ];
    const expense = <(String, int, int)>[
      ('Makanan', 0, 4),
      ('Transportasi', 1, 1),
      ('Belanja', 2, 3),
      ('Tagihan', 3, 6),
      ('Hiburan', 4, 0),
      ('Kesehatan', 5, 5),
      ('Pendidikan', 6, 8),
      ('Lainnya', 23, 7),
    ];
    for (final c in income) {
      await d.insert('categories',
          {'name': c.$1, 'type': 'income', 'icon': c.$2, 'color': c.$3, 'is_deleted': 0});
    }
    for (final c in expense) {
      await d.insert('categories',
          {'name': c.$1, 'type': 'expense', 'icon': c.$2, 'color': c.$3, 'is_deleted': 0});
    }
  }

  // ---------------------------------------------------------------- Akun
  Future<List<Account>> getAccounts() async {
    final d = await db;
    final rows = await d.query('accounts',
        orderBy: "CASE id WHEN 'cash' THEN 0 WHEN 'wallet' THEN 1 ELSE 2 END");
    return rows.map(Account.fromMap).toList();
  }

  /// Menambah/mengurangi saldo akun. Melempar [AppException] bila saldo
  /// akan menjadi negatif.
  Future<void> _apply(DatabaseExecutor txn, String accountId, int delta) async {
    final rows = await txn.query('accounts',
        columns: ['name', 'balance'], where: 'id = ?', whereArgs: [accountId]);
    if (rows.isEmpty) throw const AppException('Akun tidak ditemukan.');
    final balance = rows.first['balance'] as int;
    final name = rows.first['name'] as String;
    if (balance + delta < 0) {
      throw AppException(
          'Saldo $name tidak mencukupi. Tersedia ${rupiah(balance)}, dibutuhkan ${rupiah(-delta)}.');
    }
    await txn.update('accounts', {'balance': balance + delta},
        where: 'id = ?', whereArgs: [accountId]);
  }

  // ------------------------------------------------------------ Kategori
  Future<List<Category>> getCategories() async {
    final d = await db;
    final rows = await d.query('categories', orderBy: 'type, id');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> insertCategory(Category c) async {
    final d = await db;
    await d.insert('categories', c.toMap());
  }

  Future<void> updateCategory(Category c) async {
    final d = await db;
    await d.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  /// Soft delete: baris tetap ada sehingga riwayat transaksi tidak rusak.
  Future<void> softDeleteCategory(int id) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.update('categories', {'is_deleted': 1}, where: 'id = ?', whereArgs: [id]);
      await txn.delete('budgets', where: 'category_id = ?', whereArgs: [id]);
    });
  }

  // ----------------------------------------------------------- Transaksi
  Future<List<TransactionItem>> getTransactions() async {
    final d = await db;
    final rows = await d.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(TransactionItem.fromMap).toList();
  }

  Future<void> addTransaction(TransactionItem t) async {
    final d = await db;
    await d.transaction((txn) async {
      await _apply(txn, t.accountId, t.isIncome ? t.amount : -t.amount);
      await txn.insert('transactions', t.toMap());
    });
  }

  Future<void> updateTransaction(TransactionItem old, TransactionItem nw) async {
    final d = await db;
    await d.transaction((txn) async {
      await _apply(txn, old.accountId, old.isIncome ? -old.amount : old.amount);
      await _apply(txn, nw.accountId, nw.isIncome ? nw.amount : -nw.amount);
      final values = nw.toMap()..remove('id');
      await txn.update('transactions', values, where: 'id = ?', whereArgs: [old.id]);
    });
  }

  Future<void> deleteTransaction(TransactionItem t) async {
    final d = await db;
    await d.transaction((txn) async {
      await _apply(txn, t.accountId, t.isIncome ? -t.amount : t.amount);
      await txn.delete('transactions', where: 'id = ?', whereArgs: [t.id]);
    });
  }

  // ------------------------------------------------------------ Anggaran
  Future<List<Budget>> getBudgets() async {
    final d = await db;
    final rows = await d.query('budgets');
    return rows.map(Budget.fromMap).toList();
  }

  /// [categoryId] null = anggaran total bulanan. [amount] <= 0 menghapus.
  Future<void> setBudget(String month, int? categoryId, int amount) async {
    final d = await db;
    await d.transaction((txn) async {
      if (categoryId == null) {
        await txn.delete('budgets',
            where: 'month = ? AND category_id IS NULL', whereArgs: [month]);
      } else {
        await txn.delete('budgets',
            where: 'month = ? AND category_id = ?', whereArgs: [month, categoryId]);
      }
      if (amount > 0) {
        await txn.insert('budgets',
            {'month': month, 'category_id': categoryId, 'amount': amount});
      }
    });
  }

  Future<void> copyBudgets(String from, String to) async {
    final d = await db;
    await d.transaction((txn) async {
      final rows = await txn.query('budgets', where: 'month = ?', whereArgs: [from]);
      await txn.delete('budgets', where: 'month = ?', whereArgs: [to]);
      for (final r in rows) {
        await txn.insert('budgets',
            {'month': to, 'category_id': r['category_id'], 'amount': r['amount']});
      }
    });
  }

  // ------------------------------------------------------------ Tabungan
  Future<List<SavingMutation>> getSavings() async {
    final d = await db;
    final rows = await d.query('savings', orderBy: 'date DESC, id DESC');
    return rows.map(SavingMutation.fromMap).toList();
  }

  Future<void> addSaving(String type, int amount, String note) async {
    final d = await db;
    await d.insert('savings', {
      'type': type,
      'amount': amount,
      'date': DateTime.now().toIso8601String(),
      'note': note,
      'month': null,
    });
  }

  Future<Map<String, int>> getClosings() async {
    final d = await db;
    final rows = await d.query('month_closings');
    return {for (final r in rows) r['month'] as String: r['surplus'] as int};
  }

  /// Tutup buku: mencatat penutupan bulan dan memindahkan sisa anggaran
  /// ke tabungan dalam satu transaksi database.
  Future<void> closeMonth(String month, int budget, int spent, String note) async {
    final d = await db;
    await d.transaction((txn) async {
      final exist =
          await txn.query('month_closings', where: 'month = ?', whereArgs: [month]);
      if (exist.isNotEmpty) throw const AppException('Bulan ini sudah ditutup.');
      final surplus = budget - spent;
      if (surplus <= 0) {
        throw const AppException('Tidak ada sisa anggaran untuk dipindahkan ke tabungan.');
      }
      final now = DateTime.now().toIso8601String();
      await txn.insert('month_closings', {
        'month': month,
        'budget': budget,
        'spent': spent,
        'surplus': surplus,
        'closed_at': now,
      });
      await txn.insert('savings', {
        'type': 'in',
        'amount': surplus,
        'date': now,
        'note': note,
        'month': month,
      });
    });
  }
}
