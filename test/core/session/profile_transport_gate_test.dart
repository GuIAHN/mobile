import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import '../network/profile_credentials_test.dart' show token;

void main() {
  test('refuses manual switch while publishing and cancels reads at transition',
      () {
    final gate = ProfileTransportGate();
    addTearDown(gate.dispose);
    gate.acceptContext(userId: 'u1', role: 'STORE');
    final write = CancelToken(), read = CancelToken();
    gate.attach(read, writing: false);
    gate.attach(write, writing: true);
    expect(gate.beginTransition(), isFalse);
    expect(read.isCancelled, isFalse);
    gate.release(write);
    expect(gate.beginTransition(), isTrue);
    expect(read.isCancelled, isTrue);
    expect(() => gate.attach(CancelToken(), writing: true),
        throwsA(isA<ProfileContextChangedException>()));
    gate.acceptContext(userId: 'u1', role: 'WORKSHOP');
    expect(gate.snapshot.epoch, 1);
    expect(gate.snapshot.blocked, isFalse);
  });
  test('quarantines a refreshed token from a different active profile',
      () async {
    final gate = ProfileTransportGate();
    addTearDown(gate.dispose);
    gate.acceptContext(userId: 'u1', role: 'STORE');
    final mismatch = gate.onMismatch.first;
    gate.verifyToken(token('WORKSHOP'));
    await mismatch;
    expect(gate.snapshot.blocked, isTrue);
    gate.endSession();
    expect(gate.snapshot.userId, isNull);
  });
}
