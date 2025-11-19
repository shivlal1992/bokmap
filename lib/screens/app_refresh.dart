import 'package:flutter/material.dart';

/// Global refresh notifier
class AppRefresh {
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Call this to trigger refresh everywhere
  static void trigger() {
    notifier.value++;
  }
}
