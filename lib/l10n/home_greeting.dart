import 'package:flutter/widgets.dart';

/// Greeting translations mirror the ARB entries. This handwritten helper
/// keeps the existing generated localization sources untouched.
String homeGreeting(Locale locale, DateTime time, String? profileName) {
  final hindi = locale.languageCode == 'hi';
  final greeting = time.hour < 12
      ? (hindi ? 'सुप्रभात' : 'Good morning')
      : time.hour < 17
      ? (hindi ? 'नमस्कार' : 'Good afternoon')
      : (hindi ? 'शुभ संध्या' : 'Good evening');
  final name = profileName?.trim() ?? '';
  return name.isEmpty ? greeting : '$greeting, $name';
}

DateTime nextGreetingChange(DateTime now) {
  if (now.hour < 12) return DateTime(now.year, now.month, now.day, 12);
  if (now.hour < 17) return DateTime(now.year, now.month, now.day, 17);
  return DateTime(now.year, now.month, now.day + 1);
}
