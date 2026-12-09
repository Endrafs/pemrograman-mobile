import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/app_state.dart';

const List<String> _accentPresets = [
  '#7C3AED',
  '#0EA5E9',
  '#10B981',
  '#F43F5E',
  '#F59E0B',
  '#EC4899',
  '#14B8A6',
  '#6366F1',
];

String themeModeLabel(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'Terang';
    case ThemeMode.dark:
      return 'Gelap';
    case ThemeMode.system:
      return 'Ikuti sistem';
  }
}

/// Membuka panel pilihan tema (terang/gelap/sistem) dan warna aksen.
/// Pilihan disimpan di perangkat sehingga tidak mengubah pengaturan admin.
Future<void> showAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Consumer<AppState>(
            builder: (context, state, _) {
              final accent = state.accent;

              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Tampilan aplikasi',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Atur mode terang/gelap dan warna aksen sesuai selera. '
                    'Pengaturan ini hanya berlaku di perangkat ini.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _Label('Mode tampilan'),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    key: const Key('appearance_theme_mode'),
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined, size: 17),
                        label: Text('Terang'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined, size: 17),
                        label: Text('Gelap'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined, size: 17),
                        label: Text('Sistem'),
                      ),
                    ],
                    selected: {state.themeMode},
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      textStyle: MaterialStateProperty.all(
                        const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    onSelectionChanged: (selection) {
                      state.setThemeMode(selection.first);
                    },
                  ),
                  const SizedBox(height: 24),
                  _Label('Warna aksen'),
                  const SizedBox(height: 4),
                  Text(
                    state.accentOverrideHex == null
                        ? 'Mengikuti warna dari admin (${state.settings.accentHex.toUpperCase()}).'
                        : 'Warna pilihan Anda: ${state.accentHex}.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _AccentDot(
                        color: state.settings.accent,
                        label: 'Admin',
                        selected: state.accentOverrideHex == null,
                        onTap: () => state.setAccentOverride(null),
                      ),
                      for (final hex in _accentPresets)
                        _AccentDot(
                          color: _colorFromHex(hex),
                          label: hex,
                          selected:
                              state.accentHex.toUpperCase() ==
                              hex.toUpperCase(),
                          onTap: () => state.setAccentOverride(hex),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: accent.withOpacity(0.28)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.preview_outlined, color: accent, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pratinjau: ${themeModeLabel(state.themeMode)} '
                            'dengan aksen ${state.accentHex}.',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 11.5,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Selesai'),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

Color _colorFromHex(String hex) {
  final cleaned = hex.replaceAll('#', '').trim();
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) {
    return const Color(0xFF7C3AED);
  }
  return Color(0xFF000000 | value);
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.text : Colors.transparent,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: selected
              ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
