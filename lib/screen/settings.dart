
import 'package:flutter/material.dart';
import 'package:wild_music/storage/theme.dart';
import 'package:wild_music/widget/settings_snippet.dart';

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

    static const Color background = Color(0xFF09090D);
    static const Color surface = Color(0xFF17171E);
    static const Color borderColor = Color(0xFF292832);
    static const Color mutedText = Color(0xFF9997A5);

    String colorToHex(Color color) {
        return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    }

    @override
    void initState() {
        super.initState();

        primaryController = TextEditingController(
            text: colorToHex(primaryColor),
        );

        secondaryController = TextEditingController(
            text: colorToHex(secondColor),
        );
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
                _snackBar(
                    'Введите корректный HEX-код, например #C1121F',
                    Icons.error_outline_rounded,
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
            _snackBar(
                'Оформление успешно сохранено',
                Icons.check_circle_outline_rounded,
            ),
        );

        setState(() {});
    }

    SnackBar _snackBar(String message, IconData icon) {
        return SnackBar(
            backgroundColor: const Color(0xFF26232F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
            ),
            content: Row(
                children: [
                    Icon(icon, color: Colors.white70),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(
                            message,
                            style: const TextStyle(
                                color: Colors.white,
                            ),
                        ),
                    ),
                ],
            ),
        );
    }

    Widget _sectionHeader({
        required IconData icon,
        required String title,
        required String description,
        required Color accent,
    }) {
        return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                        icon,
                        color: accent,
                        size: 23,
                    ),
                ),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Text(
                                title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                                description,
                                style: const TextStyle(
                                    color: mutedText,
                                    fontSize: 12,
                                    height: 1.5,
                                ),
                            ),
                        ],
                    ),
                ),
            ],
        );
    }

    Widget _sectionCard({
        required Widget child,
    }) {
        return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: borderColor,
                    width: 1,
                ),
                boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                    ),
                ],
            ),
            child: child,
        );
    }

    Widget _hero(Color accent) {
        return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                        accent.withValues(alpha: 0.22),
                        const Color(0xFF1A1622),
                        const Color(0xFF111116),
                    ],
                ),
                border: Border.all(
                    color: accent.withValues(alpha: 0.24),
                ),
            ),
            child: Stack(
                children: [
                    Positioned(
                        right: -28,
                        top: -26,
                        child: Icon(
                            Icons.graphic_eq_rounded,
                            color: accent.withValues(alpha: 0.10),
                            size: 150,
                        ),
                    ),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                    'WILD CUSTOMIZATION',
                                    style: TextStyle(
                                        color: primaryColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.8,
                                    ),
                                ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                                'Твой звук.\nТвой стиль.',
                                style: TextStyle(
                                    fontSize: 30,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1,
                                    color: Colors.white,
                                ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                                'Подбери настроение для своей музыки.\nКаждая деталь — под твой вкус.',
                                style: TextStyle(
                                    fontSize: 13,
                                    height: 1.6,
                                    color: Color(0xFFBAB6C4),
                                ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                                children: [
                                    for (final color in [
                                        primaryColor,
                                        secondColor,
                                        const Color(0xFFFF729F),
                                        const Color(0xFF68D7C4),
                                    ])
                                        Padding(
                                            padding: const EdgeInsets.only(
                                                right: 8,
                                            ),
                                            child: Container(
                                                width: 23,
                                                height: 23,
                                                decoration: BoxDecoration(
                                                    color: color,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                        color: Colors.white24,
                                                    ),
                                                ),
                                            ),
                                        ),
                                ],
                            ),
                        ],
                    ),
                ],
            ),
        );
    }

    @override
    Widget build(BuildContext context) {
        final accent = secondColor;

        return Scaffold(
            backgroundColor: background,
            appBar: AppBar(
                backgroundColor: background,
                foregroundColor: Colors.white,
                elevation: 0,
                centerTitle: false,
                title: const Text(
                    'Оформление',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        letterSpacing: -0.5,
                    ),
                ),
                actions: [
                    Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Icon(
                            Icons.palette_outlined,
                            color: accent,
                        ),
                    ),
                ],
            ),
            body: SafeArea(
                child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            _hero(accent),

                            const SizedBox(height: 36),

                            _sectionHeader(
                                icon: Icons.auto_awesome_rounded,
                                title: 'Готовые темы',
                                description:
                                    'Выбери оформление из нашей коллекции.',
                                accent: accent,
                            ),

                            const SizedBox(height: 18),

                            _sectionCard(
                                child: SizedBox(
                                    height: 500,
                                    child: PresetTheme(
                                        onSelected: (theme) async {
                                            await saveTheme(
                                                primary: theme.primaryColor,
                                                secondary: theme.secondColor,
                                            );

                                            if (!mounted) return;

                                            primaryController.text = colorToHex(theme.primaryColor);
                                            secondaryController.text = colorToHex(theme.secondColor);

                                            widget.onThemeChanged();
                                            setState(() {});
                                        },
                                    ),
                                ),
                            ),

                            const SizedBox(height: 36),

                            _sectionHeader(
                                icon: Icons.tune_rounded,
                                title: 'Редактор темы',
                                description:
                                    'Создай собственную палитру и сохрани её.',
                                accent: accent,
                            ),

                            const SizedBox(height: 18),

                            _sectionCard(
                                child: EditorTheme(
                                    primaryController: primaryController,
                                    secondaryController: secondaryController,
                                    voidSave: save,
                                ),
                            ),

                            const SizedBox(height: 28),

                            Center(
                                child: Column(
                                    children: [
                                        Icon(
                                            Icons.music_note_rounded,
                                            color: accent.withValues(
                                                alpha: 0.6,
                                            ),
                                            size: 22,
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                            'WILD MUSIC',
                                            style: TextStyle(
                                                color: mutedText,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 3,
                                            ),
                                        ),
                                        const SizedBox(height: 5),
                                        const Text(
                                            'Your music. Your rules.',
                                            style: TextStyle(
                                                color: Color(0xFF777480),
                                                fontSize: 11,
                                            ),
                                        ),
                                    ],
                                ),
                            ),
                        ],
                    ),
                ),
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
