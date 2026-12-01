import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AppController extends ChangeNotifier {
  final DatabaseService _db = DatabaseService.instance;

  bool loading = true;
  String? error;

  List<Account> accounts = const [];
  List<Category> categories = const []; // termasuk yang sudah dihapus (soft delete)
  List<TransactionItem> transactions = const [];
  List<Budget> budgets = const [];
  List<SavingMutation> savings = const [];
  Map<String, int> closings = const {};

  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  // ------------------------------------------------------------ Lifecycle
  Future<void> load() async {
    try {
      await _refresh();
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _refresh() async {
    accounts = await _db.getAccounts();
    categories = await _db.getCategories();
    transactions = await _db.getTransactions();
    budgets = await _db.getBudgets();
    savings = await _db.getSavings();
    closings = await _db.getClosings();
  }

  Future<void> _mutate(Future<void> Function() action) async {
    await action();
    await _refresh();
    notifyListeners();
  }

  // ------------------------------------------------------------ Bulan aktif
  void shiftMonth(int delta) {
    selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + delta);
    notifyListeners();
  }

  // ------------------------------------------------------------ Query
  int get totalBalance => accounts.fold<int>(0, (s, a) => s + a.balance);

  Account accountById(String id) => accounts.firstWhere(
        (a) => a.id == id,
        orElse: () => Account(id: id, name: id, balance: 0),
      );

  List<Category> activeCategories(String type) =>
      categories.where((c) => c.type == type && !c.isDeleted).toList();

  Category? categoryById(int id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<TransactionItem> txOfMonth(DateTime m) =>
      transactions.where((t) => sameMonth(t.date, m)).toList();

  int totalOf(DateTime m, String type) => txOfMonth(m)
      .where((t) => t.type == type)
      .fold<int>(0, (s, t) => s + t.amount);

  Map<int, int> expenseByCategory(DateTime m) {
    final map = <int, int>{};
    for (final t in txOfMonth(m)) {
      if (t.isIncome) continue;
      map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
    }
    return map;
  }

  int budgetOf(DateTime m, int? categoryId) {
    final key = monthKey(m);
    for (final b in budgets) {
      if (b.month == key && b.categoryId == categoryId) return b.amount;
    }
    return 0;
  }

  /// Anggaran total yang diset; bila belum ada, dijumlahkan dari batas kategori.
  int effectiveBudget(DateTime m) {
    final total = budgetOf(m, null);
    if (total > 0) return total;
    final key = monthKey(m);
    var sum = 0;
    for (final b in budgets) {
      if (b.month == key && b.categoryId != null) sum += b.amount;
    }
    return sum;
  }

  bool hasExplicitTotal(DateTime m) => budgetOf(m, null) > 0;

  bool isClosed(DateTime m) => closings.containsKey(monthKey(m));

  int get savingsBalance =>
      savings.fold<int>(0, (s, e) => e.isIn ? s + e.amount : s - e.amount);

  bool hasBudgetsIn(DateTime m) {
    final key = monthKey(m);
    return budgets.any((b) => b.month == key);
  }

  // ------------------------------------------------------------ Evaluasi
  Evaluation evaluate(DateTime m) {
    final budget = effectiveBudget(m);
    final spent = totalOf(m, 'expense');
    final income = totalOf(m, 'income');

    final usages = <CategoryUsage>[];
    expenseByCategory(m).forEach((id, value) {
      final cat = categoryById(id);
      usages.add(CategoryUsage(
        name: cat?.name ?? 'Tanpa kategori',
        color: cat?.colorValue ?? AppColors.muted,
        icon: cat?.iconData ?? Icons.category_rounded,
        spent: value,
        limit: budgetOf(m, id),
        share: spent > 0 ? value * 100 / spent : 0.0,
      ));
    });
    usages.sort((a, b) => b.spent.compareTo(a.spent));

    final expenses = txOfMonth(m).where((t) => !t.isIncome).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top = expenses.take(10).map((t) {
      final cat = categoryById(t.categoryId);
      return EvalTx(
        date: t.date,
        category: cat?.name ?? '-',
        account: accountById(t.accountId).name,
        note: t.note,
        amount: t.amount,
      );
    }).toList();

    final notes = <String>[];
    final label = monthLabel(m);
    if (budget > 0) {
      if (spent > budget) {
        final over = (spent - budget) * 100 / budget;
        notes.add(
            'Pengeluaran $label sebesar ${rupiah(spent)} melebihi anggaran ${rupiah(budget)} '
            'sebanyak ${rupiah(spent - budget)} (${percentText(over)}%).');
      } else {
        notes.add(
            'Pengeluaran $label ${rupiah(spent)} masih di dalam anggaran ${rupiah(budget)}. '
            'Sisa anggaran ${rupiah(budget - spent)}.');
      }
    } else {
      notes.add('Anggaran bulanan belum diatur untuk $label.');
    }
    if (usages.isNotEmpty) {
      final t1 = usages.first;
      notes.add(
          'Kategori terbesar: ${t1.name} sebesar ${rupiah(t1.spent)} (${percentText(t1.share)}% dari total pengeluaran).');
      if (usages.length > 1) {
        final t2 = usages[1];
        notes.add(
            'Kategori kedua: ${t2.name} sebesar ${rupiah(t2.spent)} (${percentText(t2.share)}%).');
      }
    }
    for (final u in usages) {
      if (u.overLimit) {
        notes.add(
            'Kategori ${u.name} melewati batas ${rupiah(u.limit)} sebesar ${rupiah(u.spent - u.limit)}.');
      }
    }
    if (budget > 0 && spent > budget) {
      final focus = usages.isNotEmpty ? usages.first.name : 'kategori terbesar';
      notes.add(
          'Target bulan depan: kurangi pengeluaran minimal ${rupiah(spent - budget)}, mulai dari $focus.');
      notes.add(
          'Catat pengeluaran setiap hari dan tinjau setiap minggu agar tidak melewati batas anggaran.');
      if (income > 0 && spent > income) {
        notes.add(
            'Pengeluaran juga melebihi pemasukan bulan ini (${rupiah(income)}). '
            'Pertimbangkan menekan pengeluaran yang tidak mendesak atau menambah pemasukan.');
      }
    }

    return Evaluation(
      month: m,
      budget: budget,
      spent: spent,
      income: income,
      usages: usages,
      topTransactions: top,
      notes: notes,
    );
  }

  // ------------------------------------------------------------ Aksi: transaksi
  Future<void> saveTransaction(TransactionItem t, {TransactionItem? old}) =>
      _mutate(() async {
        if (old == null) {
          await _db.addTransaction(t);
        } else {
          await _db.updateTransaction(old, t);
        }
      });

  Future<void> removeTransaction(TransactionItem t) =>
      _mutate(() => _db.deleteTransaction(t));

  // ------------------------------------------------------------ Aksi: kategori
  Future<void> saveCategory(Category c) => _mutate(() async {
        if (c.id == null) {
          await _db.insertCategory(c);
        } else {
          await _db.updateCategory(c);
        }
      });

  Future<void> deleteCategory(Category c) =>
      _mutate(() => _db.softDeleteCategory(c.id!));

  // ------------------------------------------------------------ Aksi: anggaran
  Future<void> setBudget(DateTime m, int? categoryId, int amount) =>
      _mutate(() => _db.setBudget(monthKey(m), categoryId, amount));

  Future<void> copyBudgetsFromPrevious() async {
    final from = monthKey(DateTime(selectedMonth.year, selectedMonth.month - 1));
    final to = monthKey(selectedMonth);
    if (!budgets.any((b) => b.month == from)) {
      throw const AppException('Bulan sebelumnya belum memiliki anggaran.');
    }
    await _mutate(() => _db.copyBudgets(from, to));
  }

  Future<void> closeMonth(DateTime m) async {
    if (isClosed(m)) {
      throw AppException('Bulan ${monthLabel(m)} sudah ditutup.');
    }
    final budget = effectiveBudget(m);
    if (budget <= 0) {
      throw const AppException('Atur anggaran bulan ini terlebih dahulu.');
    }
    final spent = totalOf(m, 'expense');
    await _mutate(() =>
        _db.closeMonth(monthKey(m), budget, spent, 'Sisa anggaran ${monthLabel(m)}'));
  }

  // ------------------------------------------------------------ Aksi: tabungan
  Future<void> addSaving(String type, int amount, String note) async {
    if (amount <= 0) throw const AppException('Nominal harus lebih dari 0.');
    if (type == 'out' && amount > savingsBalance) {
      throw AppException(
          'Saldo tabungan tidak mencukupi. Tersedia ${rupiah(savingsBalance)}.');
    }
    final fallback = type == 'in' ? 'Setoran tabungan' : 'Penarikan tabungan';
    await _mutate(
        () => _db.addSaving(type, amount, note.isEmpty ? fallback : note));
  }
}
