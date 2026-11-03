
import 'package:flutter/material.dart';
import 'package:wild_music/model/themePreset.dart';
import 'package:wild_music/storage/theme.dart';

// ==================== HELPERS ====================

Color readableColor(Color background) {
    return ThemeData.estimateBrightnessForColor(background) ==
            Brightness.dark
        ? Colors.white
        : Colors.black;
}

String colorToHex(Color color) {
    return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

// ==================== PRESETS ====================

class PresetTheme extends StatefulWidget {
    const PresetTheme({
        super.key,
        this.onSelected,
    });

    final Future<void> Function(ThemePresetModel)? onSelected;

    @override
    State<PresetTheme> createState() => PresetThemeState();
}

class PresetThemeState extends State<PresetTheme> {
    late final List<ThemePresetModel> presets;
    int? selectedIndex;
    bool isApplying = false;

    @override
    void initState() {
        super.initState();

        presets = [
            ThemePresetModel(
                name: 'Ночная сакура',
                primaryColor: hexToColor('#0B0F2A'),
                secondColor: hexToColor('#FF00A8'),
            ),
            ThemePresetModel(
                name: 'Асфальт в крови',
                primaryColor: hexToColor('#2B2D42'),
                secondColor: hexToColor('#EF233C'),
            ),
            ThemePresetModel(
                name: 'Пепельная чернильница',
                primaryColor: hexToColor('#9D9D9D'),
                secondColor: hexToColor('#121A3A'),
            ),
            ThemePresetModel(
                name: 'Угольный лайм',
                primaryColor: hexToColor('#1C1C1E'),
                secondColor: hexToColor('#C6FF00'),
            ),
        ];

        for (int i = 0; i < presets.length; i++) {
            final preset = presets[i];

            if (preset.primaryColor == primaryColor &&
                preset.secondColor == secondColor) {
                selectedIndex = i;
                break;
            }
        }
    }

    Future<void> selectTheme(int index) async {
        if (isApplying) return;

        setState(() {
            isApplying = true;
        });

        final theme = presets[index];

        try {
            if (widget.onSelected != null) {
                await widget.onSelected!(theme);
            } else {
                await saveTheme(
                    primary: theme.primaryColor,
                    secondary: theme.secondColor,
                );
            }

            if (!mounted) return;

            setState(() {
                selectedIndex = index;
            });
        } catch (error) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        'Не удалось применить тему: $error',
                    ),
                ),
            );
        } finally {
            if (mounted) {
                setState(() {
                    isApplying = false;
                });
            }
        }
    }

    @override
    Widget build(BuildContext context) {
        return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: presets.length,
            separatorBuilder: (_, __) {
                return const SizedBox(height: 10);
            },
            itemBuilder: (context, index) {
                final theme = presets[index];

                return CardTheme(
                    theme: theme,
                    selected: selectedIndex == index,
                    onTap: isApplying
                        ? null
                        : () => selectTheme(index),
                );
            },
        );
    }
}

// ==================== PRESET CARD ====================

class CardTheme extends StatelessWidget {
    const CardTheme({
        super.key,
        required this.theme,
        this.selected = false,
        this.onTap,
    });

    final ThemePresetModel theme;
    final bool selected;
    final VoidCallback? onTap;

    @override
    Widget build(BuildContext context) {
        final background = theme.primaryColor;
        final accent = theme.secondColor;
        final foreground = readableColor(background);

        return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: background,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                    color: selected
                        ? accent
                        : accent.withValues(alpha: 0.45),
                    width: selected ? 2 : 1,
                ),
            ),
            child: InkWell(
                onTap: onTap,
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Row(
                                children: [
                                    Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                            color: accent.withValues(
                                                alpha: 0.18,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(13),
                                        ),
                                        child: Icon(
                                            Icons.palette_outlined,
                                            color: foreground,
                                        ),
                                    ),

                                    const SizedBox(width: 12),

                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                                Text(
                                                    theme.name,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                        color: foreground,
                                                        fontSize: 17,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                    ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                    selected
                                                        ? 'Тема выбрана'
                                                        : 'Нажми, чтобы применить',
                                                    style: TextStyle(
                                                        color: foreground
                                                            .withValues(
                                                                alpha: 0.65,
                                                            ),
                                                        fontSize: 11,
                                                    ),
                                                ),
                                            ],
                                        ),
                                    ),

                                    Icon(
                                        selected
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                .arrow_forward_ios_rounded,
                                        color: selected
                                            ? accent
                                            : foreground.withValues(
                                                alpha: 0.7,
                                            ),
                                        size: selected ? 24 : 16,
                                    ),
                                ],
                            ),

                            const SizedBox(height: 16),

                            Row(
                                children: [
                                    _colorPreview(
                                        background,
                                        'Фон',
                                    ),
                                    const SizedBox(width: 10),
                                    _colorPreview(
                                        accent,
                                        'Акцент',
                                    ),
                                ],
                            ),
                        ],
                    ),
                ),
            ),
        );
    }

    Widget _colorPreview(Color color, String label) {
        return Expanded(
            child: Container(
                height: 50,
                decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                    ),
                ),
                child: Center(
                    child: Text(
                        label,
                        style: TextStyle(
                            color: readableColor(color),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                        ),
                    ),
                ),
            ),
        );
    }
}

// ==================== THEME EDITOR ====================

class EditorTheme extends StatefulWidget {
    const EditorTheme({
        super.key,
        required this.primaryController,
        required this.secondaryController,
        required this.voidSave,
    });

    final TextEditingController primaryController;
    final TextEditingController secondaryController;
    final VoidCallback voidSave;

    @override
    State<EditorTheme> createState() => EditorThemeState();
}

class EditorThemeState extends State<EditorTheme> {
    late Color previewPrimary;
    late Color previewSecondary;

    static const Color surface = Color(0xFF22222A);
    static const Color fieldBackground = Color(0xFF111116);

    @override
    void initState() {
        super.initState();

        previewPrimary = primaryColor;
        previewSecondary = secondColor;

        widget.primaryController.addListener(updatePreview);
        widget.secondaryController.addListener(updatePreview);

        updatePreview();
    }

    @override
    void didUpdateWidget(covariant EditorTheme oldWidget) {
        super.didUpdateWidget(oldWidget);

        if (oldWidget.primaryController !=
            widget.primaryController) {
            oldWidget.primaryController.removeListener(updatePreview);
            widget.primaryController.addListener(updatePreview);
        }

        if (oldWidget.secondaryController !=
            widget.secondaryController) {
            oldWidget.secondaryController.removeListener(updatePreview);
            widget.secondaryController.addListener(updatePreview);
        }

        updatePreview();
    }

    Color parseColor(String value, Color fallback) {
        final hex = value.trim().replaceFirst('#', '');

        if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
            return fallback;
        }

        return hexToColor('#$hex');
    }

    void updatePreview() {
        if (!mounted) return;

        setState(() {
            previewPrimary = parseColor(
                widget.primaryController.text,
                previewPrimary,
            );

            previewSecondary = parseColor(
                widget.secondaryController.text,
                previewSecondary,
            );
        });
    }

    void reset() {
        widget.primaryController.text = '#080808';
        widget.secondaryController.text = '#C1121F';
    }

    Widget _colorField({
        required String title,
        required TextEditingController controller,
        required Color preview,
        required IconData icon,
    }) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Row(
                    children: [
                        Icon(
                            icon,
                            color: secondColor,
                            size: 19,
                        ),
                        const SizedBox(width: 9),
                        Text(
                            title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                            ),
                        ),
                    ],
                ),

                const SizedBox(height: 12),

                Row(
                    children: [
                        Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                                color: preview,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                    color: Colors.white24,
                                ),
                                boxShadow: [
                                    BoxShadow(
                                        color: preview.withValues(
                                            alpha: 0.18,
                                        ),
                                        blurRadius: 14,
                                    ),
                                ],
                            ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                            child: TextField(
                                controller: controller,
                                maxLength: 7,
                                textCapitalization:
                                    TextCapitalization.characters,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                ),
                                decoration: InputDecoration(
                                    counterText: '',
                                    hintText: '#FFFFFF',
                                    hintStyle: const TextStyle(
                                        color: Colors.white38,
                                    ),
                                    filled: true,
                                    fillColor: fieldBackground,
                                    prefixIcon: const Icon(
                                        Icons.tag_rounded,
                                        color: Colors.white54,
                                        size: 19,
                                    ),
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                            vertical: 17,
                                            horizontal: 14,
                                        ),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(15),
                                        borderSide: BorderSide.none,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(15),
                                        borderSide: const BorderSide(
                                            color: Colors.white12,
                                        ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(15),
                                        borderSide: BorderSide(
                                            color: secondColor,
                                            width: 1.5,
                                        ),
                                    ),
                                ),
                            ),
                        ),
                    ],
                ),
            ],
        );
    }

    Widget _themePreview() {
        final foreground = readableColor(previewPrimary);
        final accentForeground = readableColor(previewSecondary);

        return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: previewPrimary,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: previewSecondary,
                    width: 1.5,
                ),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    Row(
                        children: [
                            Icon(
                                Icons.graphic_eq_rounded,
                                color: previewSecondary,
                                size: 28,
                            ),

                            const SizedBox(width: 10),

                            Expanded(
                                child: Text(
                                    'Wild Music',
                                    style: TextStyle(
                                        color: foreground,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                    ),
                                ),
                            ),

                            Icon(
                                Icons.favorite_rounded,
                                color: previewSecondary,
                                size: 20,
                            ),
                        ],
                    ),

                    const SizedBox(height: 18),

                    Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                            color: previewSecondary,
                            borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                            children: [
                                Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                        color: previewPrimary,
                                        borderRadius:
                                            BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                        Icons.music_note_rounded,
                                        color: foreground,
                                    ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                            Text(
                                                'Твой любимый трек ^_^',
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: accentForeground,
                                                    fontSize: 13,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                                'Wild Music',
                                                style: TextStyle(
                                                    color: accentForeground
                                                        .withValues(
                                                            alpha: 0.7,
                                                        ),
                                                    fontSize: 11,
                                                ),
                                            ),
                                        ],
                                    ),
                                ),

                                Icon(
                                    Icons.play_arrow_rounded,
                                    color: accentForeground,
                                    size: 30,
                                ),
                            ],
                        ),
                    ),

                    const SizedBox(height: 15),

                    Container(
                        height: 4,
                        decoration: BoxDecoration(
                            color: foreground.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                            widthFactor: 0.55,
                            child: Container(
                                decoration: BoxDecoration(
                                    color: previewSecondary,
                                    borderRadius:
                                        BorderRadius.circular(10),
                                ),
                            ),
                        ),
                    ),
                ],
            ),
        );
    }

    @override
    Widget build(BuildContext context) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                const Text(
                    'Создай собственное оформление',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                    ),
                ),

                const SizedBox(height: 7),

                const Text(
                    'Введи HEX-коды цветов. '
                    'Предпросмотр обновится автоматически.',
                    style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        height: 1.5,
                    ),
                ),

                const SizedBox(height: 25),

                _colorField(
                    title: 'Основной цвет',
                    controller: widget.primaryController,
                    preview: previewPrimary,
                    icon: Icons.format_color_fill_rounded,
                ),

                const SizedBox(height: 20),

                _colorField(
                    title: 'Акцентный цвет',
                    controller: widget.secondaryController,
                    preview: previewSecondary,
                    icon: Icons.color_lens_outlined,
                ),

                const SizedBox(height: 28),

                Row(
                    children: [
                        Icon(
                            Icons.visibility_outlined,
                            color: secondColor,
                            size: 20,
                        ),
                        const SizedBox(width: 9),
                        const Text(
                            'Пример применения',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                            ),
                        ),
                    ],
                ),

                const SizedBox(height: 14),

                _themePreview(),

                const SizedBox(height: 28),

                SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                        onPressed: widget.voidSave,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Применить тему'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: secondColor,
                            foregroundColor: readableColor(secondColor),
                            elevation: 0,
                            textStyle: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                            ),
                        ),
                    ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                        onPressed: reset,
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('Сбросить цвета'),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                            side: const BorderSide(
                                color: Colors.white24,
                            ),
                            textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                            ),
                        ),
                    ),
                ),
            ],
        );
    }

    @override
    void dispose() {
        widget.primaryController.removeListener(updatePreview);
        widget.secondaryController.removeListener(updatePreview);
        super.dispose();
    }
}
