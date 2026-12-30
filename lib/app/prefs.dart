import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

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

/// The glass colour is independent of [appearance]: a light or dark user may
/// choose either Ruby Black or Cobalt Blue. Ruby is proposed when the user has
/// never saved a choice.
final glassSkin = NotifierProvider<GlassSkinChoice, GlassSkin>(
  GlassSkinChoice.new,
);

class GlassSkinChoice extends Notifier<GlassSkin> {
  @override
  GlassSkin build() => GlassSkin.ruby;
  void change(GlassSkin value) => state = value;
}
