import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'manifest_theme.dart';
import 'theme_controller.dart';

class ThemeSelectorButton extends ConsumerWidget {
  const ThemeSelectorButton({super.key});

  Future<void> _show(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Consumer(
        builder: (context, sheetRef, _) {
          final selected = sheetRef.watch(paletteProvider);
          final selectedMode = sheetRef.watch(themeModeProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose your atmosphere',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'A considered palette for your everyday space.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('White'),
                          icon: Icon(Icons.light_mode_outlined)),
                      ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined)),
                      ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.settings_brightness_outlined)),
                    ],
                    selected: {selectedMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (values) async {
                      await sheetRef
                          .read(themeModeProvider.notifier)
                          .setMode(values.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * .58,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: ManifestTheme.palettes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final palette = ManifestTheme.palettes[index];
                        final colors = palette.preview;
                        final active = selected == palette.id;
                        return Material(
                          color: active
                              ? colors.primary.withValues(alpha: .12)
                              : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withValues(alpha: .55),
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              await sheetRef
                                  .read(paletteProvider.notifier)
                                  .setPalette(palette.id);
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(13),
                              child: Row(
                                children: [
                                  _PalettePreview(colors: colors),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          palette.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          palette.description,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (active)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: colors.primary,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
        tooltip: 'Choose aesthetic theme',
        onPressed: () => _show(context, ref),
        icon: const Icon(Icons.palette_outlined),
      );
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({required this.colors});

  final ManifestThemeColors colors;

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 44,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(child: ColoredBox(color: colors.primary)),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: ColoredBox(color: colors.surface)),
                  Expanded(child: ColoredBox(color: colors.surfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      );
}
