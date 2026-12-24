import 'dart:async';

import 'package:flutter/foundation.dart';

/// Updates local directory results after typing pauses. Clearing is immediate.
class DebouncedPeopleQuery extends ValueNotifier<String> {
  DebouncedPeopleQuery({this.delay = const Duration(milliseconds: 250)})
    : super('');

  final Duration delay;
  Timer? _timer;

  void update(String input) {
    _timer?.cancel();
    final query = input.trim();
    if (query.isEmpty) {
      value = '';
      return;
    }
    _timer = Timer(delay, () => value = query);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
