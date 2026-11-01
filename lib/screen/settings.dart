
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wild_music/theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.onThemeChanged,
  });

  final VoidCallback onThemeChanged;

  @override
  State<SettingsScreen> createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController primaryController;
  late final TextEditingController secondaryController;

  late Color previewPrimary;
  late Color previewSecondary;

  String colorToHex(Color color) {
    return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  void initState() {
    super.initState();

    previewPrimary = primaryColor;
    previewSecondary = secondColor;

    primaryController = TextEditingController(
      text: colorToHex(primaryColor),
    );

    secondaryController = TextEditingController(
      text: colorToHex(secondColor),
    );
  }

  void updatePreview() {
    setState(() {
      previewPrimary = parseColor(
        primaryController.text,
        previewPrimary,
      );

      previewSecondary = parseColor(
        secondaryController.text,
        previewSecondary,
      );
    });
  }

  Color parseColor(String value, Color fallback) {
    final hex = value.replaceFirst('#', '');

    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
      return fallback;
    }

    return hexToColor('#$hex');
  }

  bool isValidHex(String value) {
    return RegExp(
      r'^#?[0-9a-fA-F]{6}$',
    ).hasMatch(value.trim());
  }

  Future<void> save() async {
    if (!isValidHex(primaryController.text) ||
        !isValidHex(secondaryController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите корректный HEX-код, например #C1121F'),
        ),
      );
      return;
    }

    final primary = hexToColor(primaryController.text.trim());
    final secondary = hexToColor(secondaryController.text.trim());

    await saveTheme(
      primary: primary,
      secondary: secondary,
    );

    if (!mounted) return;

    widget.onThemeChanged();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Тема сохранена'),
      ),
    );

    setState(() {
      previewPrimary = primary;
      previewSecondary = secondary;
    });
  }

  void reset() {
    primaryController.text = '#080808';
    secondaryController.text = '#C1121F';

    updatePreview();
  }

  Widget colorField({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required Color preview,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: preview,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white24,
                ),
              ),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: TextField(
                controller: controller,
                onChanged: (_) => updatePreview(),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[a-fA-F0-9#]'),
                  ),
                  LengthLimitingTextInputFormatter(7),
                ],
                style: const TextStyle(
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  hintText: '#000000',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF242424),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget themePreview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: previewPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: previewSecondary,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Wild Music',
            style: TextStyle(
              color: previewSecondary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: previewSecondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.music_note,
                  color: previewPrimary,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Your music',
                    style: TextStyle(
                      color: previewPrimary,
                    ),
                  ),
                ),

                Icon(
                  Icons.play_arrow,
                  color: previewPrimary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        title: const Text('Настройки оформления'),
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF080808),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ЦВЕТОВАЯ СХЕМА',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
              letterSpacing: 2,
            ),
          ),

          const SizedBox(height: 24),

          colorField(
            title: 'Основной цвет',
            subtitle: 'Фон приложения',
            controller: primaryController,
            preview: previewPrimary,
          ),

          const SizedBox(height: 30),

          colorField(
            title: 'Дополнительный цвет',
            subtitle: 'Кнопки, карточки и акценты',
            controller: secondaryController,
            preview: previewSecondary,
          ),

          const SizedBox(height: 32),

          const Text(
            'ПРЕДПРОСМОТР',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
              letterSpacing: 2,
            ),
          ),

          const SizedBox(height: 16),

          themePreview(),

          const SizedBox(height: 32),

          ElevatedButton.icon(
            onPressed: save,
            icon: const Icon(Icons.check),
            label: const Text('Сохранить тему'),
            style: ElevatedButton.styleFrom(
              backgroundColor: previewSecondary,
              foregroundColor: previewPrimary,
              minimumSize: const Size.fromHeight(52),
            ),
          ),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Сбросить цвета'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    primaryController.dispose();
    secondaryController.dispose();
    super.dispose();
  }
}

