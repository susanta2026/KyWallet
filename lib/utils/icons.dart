import 'package:flutter/material.dart';

/// Daftar ikon kategori. Database hanya menyimpan indeks agar aman untuk
/// tree-shaking ikon pada build release.
const List<IconData> kCategoryIcons = [
  Icons.restaurant_rounded, // 0
  Icons.directions_car_rounded, // 1
  Icons.shopping_bag_rounded, // 2
  Icons.receipt_long_rounded, // 3
  Icons.movie_rounded, // 4
  Icons.local_hospital_rounded, // 5
  Icons.school_rounded, // 6
  Icons.work_rounded, // 7
  Icons.card_giftcard_rounded, // 8
  Icons.trending_up_rounded, // 9
  Icons.savings_rounded, // 10
  Icons.account_balance_rounded, // 11
  Icons.home_rounded, // 12
  Icons.pets_rounded, // 13
  Icons.flight_rounded, // 14
  Icons.sports_esports_rounded, // 15
  Icons.coffee_rounded, // 16
  Icons.fitness_center_rounded, // 17
  Icons.phone_android_rounded, // 18
  Icons.checkroom_rounded, // 19
  Icons.child_care_rounded, // 20
  Icons.local_gas_station_rounded, // 21
  Icons.wifi_rounded, // 22
  Icons.category_rounded, // 23
];

const List<Color> kCategoryColors = [
  Color(0xFF6C4DF6), // 0 ungu
  Color(0xFF3B82F6), // 1 biru
  Color(0xFF14B8A6), // 2 toska
  Color(0xFFEC4899), // 3 pink
  Color(0xFFF59E0B), // 4 oranye
  Color(0xFF22C55E), // 5 hijau
  Color(0xFFEF4444), // 6 merah
  Color(0xFF8B5CF6), // 7 violet
  Color(0xFF06B6D4), // 8 cyan
  Color(0xFFF97316), // 9 oranye tua
  Color(0xFFD946EF), // 10 magenta
  Color(0xFF84CC16), // 11 lime
];

IconData iconAt(int index) => (index >= 0 && index < kCategoryIcons.length)
    ? kCategoryIcons[index]
    : Icons.category_rounded;

Color colorAt(int index) => (index >= 0 && index < kCategoryColors.length)
    ? kCategoryColors[index]
    : kCategoryColors[0];
