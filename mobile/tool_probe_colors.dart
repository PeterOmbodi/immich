import 'package:flutter/material.dart';

void main() {
  final light = ColorScheme.fromSeed(seedColor: const Color(0xFF4150AF));
  final dark = ColorScheme.fromSeed(seedColor: const Color(0xFFACCBFA), brightness: Brightness.dark);
  void p(String label, ColorScheme s) {
    // ignore: avoid_print
    print('$label tertiary=${s.tertiary.toARGB32().toRadixString(16)} onTertiaryContainer=${s.onTertiaryContainer.toARGB32().toRadixString(16)} tertiaryContainer=${s.tertiaryContainer.toARGB32().toRadixString(16)} surface=${s.surface.toARGB32().toRadixString(16)}');
  }
  p('light', light);
  p('dark', dark);
}
