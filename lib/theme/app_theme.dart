import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const Color purple = Color(0xFF6C4DF6);
  static const Color blue = Color(0xFF3B82F6);
  static const Color teal = Color(0xFF14B8A6);
  static const Color pink = Color(0xFFEC4899);
  static const Color orange = Color(0xFFFB923C);
  static const Color green = Color(0xFF22C55E);
  static const Color yellow = Color(0xFFF5B301);
  static const Color red = Color(0xFFEF4444);
  static const Color bg = Color(0xFFF5F3FF);
  static const Color ink = Color(0xFF1F1B3A);
  static const Color muted = Color(0xFF7C7A96);
}

const LinearGradient kMainGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.purple, AppColors.blue, AppColors.teal],
);

const LinearGradient kIncomeGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.teal, Color(0xFF06B6D4)],
);

const LinearGradient kExpenseGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.pink, AppColors.orange],
);

const LinearGradient kSavingsGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF8B5CF6), AppColors.pink],
);

const LinearGradient kDeficitGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.red, AppColors.pink],
);

const LinearGradient kSafeGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.teal, AppColors.green],
);

const List<BoxShadow> kSoftShadow = [
  BoxShadow(color: Color(0x1F6C4DF6), blurRadius: 20, offset: Offset(0, 8)),
];

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.purple),
    scaffoldBackgroundColor: AppColors.bg,
  );
}

/// hijau = aman, kuning = mendekati batas, merah = melebihi anggaran.
Color budgetColor(double ratio) {
  if (ratio > 1.0) return AppColors.red;
  if (ratio >= 0.8) return AppColors.yellow;
  return AppColors.green;
}
