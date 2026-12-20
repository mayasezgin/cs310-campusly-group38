import 'package:flutter/widgets.dart';

/// Up to two initials for [name]: the first letters of its first and last
/// words, such as "AY" for "Ada Yilmaz", or one for a single word.
///
/// Letters made of several code points, such as "Ç", stay whole. Returns an
/// empty string for a blank name.
String initialsFor(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '';
  String first(String word) => word.characters.first.toUpperCase();
  final initials = first(words.first);
  return words.length == 1 ? initials : initials + first(words.last);
}
