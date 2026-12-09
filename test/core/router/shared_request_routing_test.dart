import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/router/app_router.dart';
import 'package:guiautomotriz_mobile/core/router/route_names.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';
import 'package:guiautomotriz_mobile/features/shared_request/presentation/shared_request_page.dart';

class _Storage extends SecureStorage {
  _Storage(this.signedIn);
  final bool signedIn;
  int sessionChecks = 0;
  @override
  Future<bool> hasToken() async {
    sessionChecks++;
    return signedIn;
  }

  @override
  Future<bool> hasSeenOnboarding() async => true;
}

class _Reader implements SharedRequestReader {
  final tokens = <String>[];
  @override
  Future<SharedRequest> read(String token, {required int page}) async {
    tokens.add(token);
    throw SharedRequestProblem.unavailable;
  }
}

void main() {
  final first = 'A' * 43;
  final second = 'B' * 43;

  test('only the canonical host and the shared-request path are public', () {
    expect(RouteNames.isSharedRequest(Uri.parse('/s/$first')), isTrue);
    for (final input in [
      'https://example.invalid/s/$first',
      'http://guiahn.com/s/$first',
      '/stores/$first',
      '/s/$first/edit',
      '/s/',
    ]) {
      expect(RouteNames.isSharedRequest(Uri.parse(input)), isFalse);
    }
  });

  testWidgets('an OS link arriving after startup replaces the login screen',
      (tester) async {
    final refresh = ChangeNotifier();
    final router = AppRouter(_Storage(false), refresh).router;
    addTearDown(() {
      router.dispose();
      refresh.dispose();
    });
    final reader = _Reader();
    await tester.pumpWidget(ProviderScope(
      overrides: [publicRequestReaderProvider.overrideWith((_) => reader)],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(
        router.routerDelegate.currentConfiguration.uri.path, RouteNames.login);
    await router.routeInformationProvider.didPushRouteInformation(
      RouteInformation(uri: Uri.parse('https://guiahn.com/s/$first')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SharedRequestPage), findsOneWidget);
    expect(reader.tokens, [first]);
  });

  for (final signedIn in [false, true]) {
    testWidgets('cold link and subsequent OS link (signed in: $signedIn)',
        (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.defaultRouteNameTestValue = 'https://guiahn.com/s/$first';
      addTearDown(dispatcher.clearDefaultRouteNameTestValue);
      final storage = _Storage(signedIn);
      final refresh = ChangeNotifier();
      final router = AppRouter(storage, refresh).router;
      addTearDown(() {
        router.dispose();
        refresh.dispose();
      });
      final reader = _Reader();
      await tester.pumpWidget(ProviderScope(
        overrides: [publicRequestReaderProvider.overrideWith((_) => reader)],
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SharedRequestPage), findsOneWidget);
      expect(reader.tokens, [first]);
      refresh.notifyListeners();
      await tester.pumpAndSettle();
      await router.routeInformationProvider
          .didPushRouteInformation(RouteInformation(
        uri: Uri.parse('https://guiahn.com/s/$second'),
      ));
      await tester.pumpAndSettle();
      expect(reader.tokens, [first, second]);
      expect(storage.sessionChecks, 0);

      if (!signedIn) {
        router.go(RouteNames.notifications);
        await tester.pumpAndSettle();
        expect(router.routerDelegate.currentConfiguration.uri.path,
            RouteNames.login);
      }
    });
  }
}
