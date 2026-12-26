import 'dart:async';

/// Small cooperative cancellation token used by downloads and translation.
class CancellationToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in List<void Function()>.of(_listeners)) {
      try {
        l();
      } catch (_) {
        // Listeners must not break cancellation.
      }
    }
    _listeners.clear();
  }

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void throwIfCancelled() {
    if (_cancelled) {
      throw TimeoutException('cancelled');
    }
  }
}
