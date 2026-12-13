import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api.dart';
import '../core/outbox.dart';
import '../features/auth/session.dart';
import '../features/record/progress_refresh.dart';

/// Sends what was saved without a network when the app opens, comes back to the front and
/// every half minute while something is waiting (AC-27).
class OutboxSync extends ConsumerStatefulWidget {
  const OutboxSync({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<OutboxSync> createState() => _OutboxSyncState();
}

class _OutboxSyncState extends ConsumerState<OutboxSync>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _flush());
    unawaited(_flush());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_flush());
  }

  Future<void> _flush() async {
    if (_running || ref.read(sessionProvider).value == null) return;
    _running = true;
    try {
      final outbox = ref.read(outboxProvider);
      if (await outbox.length == 0) return;
      final sent = await outbox.flush(ref.read(apiClientProvider));
      if (sent > 0 && mounted) refreshProgress(ref);
    } finally {
      _running = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
