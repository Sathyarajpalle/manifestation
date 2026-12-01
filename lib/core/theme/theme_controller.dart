import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'manifest_theme.dart';

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>(
    (ref) => ThemeModeController()..load());
final paletteProvider = StateNotifierProvider<PaletteController, String>(
    (ref) => PaletteController()..load());

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController() : super(ThemeMode.system);
  static const _key = 'manifest.appearance.themeMode.v1';
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(_key) ?? 'system';
    state = switch (v) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _key,
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system'
        });
  }
}

class PaletteController extends StateNotifier<String> {
  PaletteController() : super('still');
  static const _key = 'manifest.appearance.palette.v1';
  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedPalette = preferences.getString(_key);
    state = ManifestTheme.paletteIds.contains(savedPalette)
        ? savedPalette!
        : 'still';
  }

  Future<void> setPalette(String value) async {
    state = value;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, value);
  }
}
