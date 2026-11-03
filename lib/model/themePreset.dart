import 'package:flutter/painting.dart';

class ThemePresetModel {
    ThemePresetModel({
        required this.name,
        required this.primaryColor,
        required this.secondColor
    });

    final String name;
    final Color primaryColor;
    final Color secondColor;
}
