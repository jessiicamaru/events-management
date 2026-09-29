import 'package:flutter/widgets.dart';

/// The letter an avatar draws for [name]: its first character, upper-cased, or "?" when it has
/// none. An empty squad name used to crash the squad list, which took `name[0]`.
String initialOf(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
}
