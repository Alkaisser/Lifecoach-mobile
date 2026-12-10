import 'dart:async';

import 'package:lifecoach/features/voice/capture.dart';

class FakeCapture<T> implements Capture<T> {
  FakeCapture(this.result, {this.allowed = true});

  final T? result;
  final bool allowed;
  final _levels = StreamController<double>.broadcast();
  int stops = 0;
  bool disposed = false;

  @override
  Future<bool> start() async => allowed;

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<T?> stop() async {
    stops++;
    return result;
  }

  @override
  Future<void> dispose() async => disposed = true;
}
