import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final language = NotifierProvider<Language, String>(Language.new);

class Language extends Notifier<String> {
  @override
  String build() => 'en';
  void change(String value) => state = value;
}

final appearance = NotifierProvider<Appearance, ThemeMode>(Appearance.new);

class Appearance extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;
  void change(ThemeMode value) => state = value;
}
