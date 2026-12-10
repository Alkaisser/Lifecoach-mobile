/// Listens to the user once: [start], then [stop] for what was heard.
abstract interface class Capture<T> {
  /// False without permission or a microphone to use.
  Future<bool> start();

  /// How loud the user is while listening, from 0 to 1.
  Stream<double> get levels;

  /// Null when nothing could be captured.
  Future<T?> stop();

  /// Releases the microphone and discards what was not stopped.
  Future<void> dispose();
}
