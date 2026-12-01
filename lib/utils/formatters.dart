import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _rupiahFmt =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final NumberFormat _plainFmt = NumberFormat.decimalPattern('id_ID');

String rupiah(num value) => _rupiahFmt.format(value);
String plainNumber(num value) => _plainFmt.format(value);

int parseRupiah(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

String percentText(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

String monthKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

DateTime parseMonthKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]));
}

String monthLabel(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);
String monthShort(DateTime d) => DateFormat('MMM', 'id_ID').format(d);
String dateLabel(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String dateHeader(DateTime d) =>
    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);

bool sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Memformat input angka menjadi pola Rupiah, mis. 1500000 -> 1.500.000.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = _plainFmt.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
