import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Color hexToColor(String hexString) {
  final hex = hexString.replaceFirst('#', '');

  return Color(
    int.parse(
      hex.length == 6 ? 'FF$hex' : hex,
      radix: 16,
    ),
  );
}

Color primaryColor = hexToColor("#080808");
Color secondColor = hexToColor("#C1121F");

Future<void> loadTheme() async {
  final prefs = await SharedPreferences.getInstance();

  primaryColor = hexToColor(
    prefs.getString('primaryColor') ?? '#080808',
  );

  secondColor = hexToColor(
    prefs.getString('secondColor') ?? '#C1121F',
  );
}

Future<void> saveTheme({
  required Color primary,
  required Color secondary,
}) async {
  primaryColor = primary;
  secondColor = secondary;

  final prefs = await SharedPreferences.getInstance();

  await prefs.setString(
    'primaryColor',
    '#${primary.toARGB32().toRadixString(16).padLeft(8, '0')}',
  );

  await prefs.setString(
    'secondColor',
    '#${secondary.toARGB32().toRadixString(16).padLeft(8, '0')}',
  );
}
