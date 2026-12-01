abstract class SessionLifecycle {
  Stream<void> get onSessionInvalidated;
  void markSessionActive();
  Future<void> endSession();
}
