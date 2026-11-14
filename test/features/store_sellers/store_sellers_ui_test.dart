import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/store_seller.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/entities/seller_owner.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/repositories/store_sellers_repository.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/usecases/store_sellers_usecases.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/presentation/providers/store_sellers_providers.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/presentation/widgets/store_sellers_sheet.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/presentation/widgets/seller_picker_sheet.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/presentation/widgets/offer_seller_control.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart' as qa;

class SellersFake implements StoreSellersRepository {
  List<StoreSeller> items = [
    const StoreSeller(id: 'a', name: 'Ana María Rodríguez'),
    const StoreSeller(id: 'b', name: 'José Pérez')
  ];
  String? phone;
  String? assigned = 'a';
  int writes = 0;
  Failure? assignmentFailure;
  Failure? saveFailure;
  Completer<Either<Failure, void>>? assignmentPending;
  @override
  Future<Either<Failure, List<StoreSeller>>> list() async => Right(items);
  @override
  Future<Either<Failure, StoreSeller>> save(String name, {String? id}) async {
    if (saveFailure != null) return Left(saveFailure!);
    final next = StoreSeller(id: id ?? 'c', name: name);
    items = [...items.where((s) => s.id != id), next];
    return Right(next);
  }

  @override
  Future<Either<Failure, void>> remove(String id) async {
    items = items.where((s) => s.id != id).toList();
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> assign(String offerId, String? sellerId) async {
    writes++;
    if (assignmentPending != null) return assignmentPending!.future;
    if (assignmentFailure != null) return Left(assignmentFailure!);
    assigned = sellerId;
    return const Right(null);
  }

  @override
  Future<Either<Failure, String?>> selected(SellerOwner owner) async =>
      Right(phone);
  @override
  Future<Either<Failure, void>> select(
      SellerOwner owner, String? sellerId) async {
    phone = sellerId;
    return const Right(null);
  }
}

void main() {
  setUpAll(qa.loadQaFonts);
  late SellersFake repo;
  setUp(() => repo = SellersFake());
  Future<void> mount(WidgetTester tester, Widget child,
      {double width = 430,
      double scale = 1,
      double keyboard = 0,
      AsyncValue<List<StoreSeller>>? list,
      GlobalKey? capture}) async {
    tester.view.physicalSize = Size(width, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          storeSellersRepositoryProvider.overrideWithValue(repo),
          sellerOwnerProvider.overrideWith(
              (ref) async => const SellerOwner('account', 'store')),
          selectPhoneSellerUseCaseProvider
              .overrideWithValue(SelectPhoneSellerUseCase(repo)),
          if (list != null)
            storeSellersProvider.overrideWith((ref) async => list.when(
                data: (v) => v,
                error: (e, s) => throw e,
                loading: () => Completer<List<StoreSeller>>().future)),
        ],
        child: RepaintBoundary(
            key: capture,
            child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                        disableAnimations: true,
                        viewInsets: EdgeInsets.only(bottom: keyboard),
                        padding: const EdgeInsets.only(top: 44, bottom: 34)),
                    child: child!),
                home: Scaffold(body: SafeArea(child: child))))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final stage in ['loading', 'error', 'empty', 'data']) {
        testWidgets(
            'management $stage fits $width at ${scale}x with safe areas',
            (tester) async {
          final key = GlobalKey();
          final state = switch (stage) {
            'loading' => const AsyncLoading<List<StoreSeller>>(),
            'error' => AsyncError<List<StoreSeller>>(
                const NetworkFailure(), StackTrace.current),
            'empty' => const AsyncData<List<StoreSeller>>([]),
            _ => AsyncData(repo.items),
          };
          await mount(tester, const StoreSellersSheet(),
              width: width, scale: scale, list: state, capture: key);
          expect(tester.takeException(), isNull);
          await qa.capture(
              tester, key, 'phase5-management-$stage-$width-${scale}x');
          if (stage == 'data' || stage == 'empty') {
            final add = find.widgetWithText(ElevatedButton, 'AÑADIR VENDEDOR');
            await tester.scrollUntilVisible(add, 180,
                scrollable: find
                    .descendant(
                        of: find.byType(StoreSellersSheet),
                        matching: find.byType(Scrollable))
                    .first,
                maxScrolls: 30);
            await tester.pump();
            expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
            expect(tester.getRect(find.text('AÑADIR VENDEDOR')).bottom,
                lessThanOrEqualTo(tester.getRect(add).bottom));
          }
          await qa.capture(
              tester, key, 'phase5-management-actions-$stage-$width-${scale}x');
        });
      }
    }
  }
  for (final width in [320.0, 430.0]) {
    testWidgets('name form fits $width with keyboard, 2x text and validation',
        (tester) async {
      final key = GlobalKey();
      await mount(
          tester,
          Builder(
              builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const SellerNameDialog()),
                  child: const Text('Abrir'))),
          width: width,
          scale: 2,
          keyboard: 240,
          capture: key);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(
          find.text('Escribe un nombre de 1 a 60 caracteres.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'phase5-name-form-$width-2x-keyboard');
    });
  }
  for (final width in [320.0, 430.0]) {
    testWidgets('profile entry opens a compact bottom sheet at $width',
        (tester) async {
      final key = GlobalKey();
      await mount(tester, const StoreSellersEntry(),
          width: width, capture: key);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vendedores'));
      await tester.pumpAndSettle();
      final surface = find
          .descendant(
              of: find.byType(StoreSellersSheet),
              matching: find.byType(Material))
          .first;
      expect(tester.getRect(surface).top, greaterThan(200));
      expect(tester.getRect(surface).bottom, lessThanOrEqualTo(850));
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'phase5-profile-modal-$width');
    });
  }
  testWidgets(
      'loading seller modals stay compact while the response is pending',
      (tester) async {
    for (final sheet in <Widget>[
      const SellerPickerSheet(),
      const StoreSellersSheet()
    ]) {
      await mount(tester, sheet, list: const AsyncLoading<List<StoreSeller>>());
      final surface = find
          .descendant(of: find.byWidget(sheet), matching: find.byType(Material))
          .first;
      expect(tester.getSize(surface).height, lessThan(300));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
  testWidgets(
      'phone selection changes only future offers and supports Sin vendedor',
      (tester) async {
    await mount(tester, const StoreSellersSheet());
    await tester.pumpAndSettle();
    await tester.tap(find.text('José Pérez'));
    await tester.pumpAndSettle();
    expect(repo.phone, 'b');
    expect(repo.writes, 0);
    expect(repo.assigned, 'a');
    await tester.tap(find.text('Sin vendedor'));
    await tester.pumpAndSettle();
    expect(repo.phone, isNull);
    expect(repo.assigned, 'a');
  });
  testWidgets('name conflict stays in form and can be corrected',
      (tester) async {
    repo.saveFailure = const SellerFailure(SellerFailureReason.nameTaken);
    await mount(tester, const StoreSellersSheet());
    await tester.pumpAndSettle();
    await tester.tap(find.text('AÑADIR VENDEDOR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ana María Rodríguez');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Ya tienes un vendedor con ese nombre.'), findsOneWidget);
    repo.saveFailure = null;
    await tester.enterText(find.byType(TextField), '  Pedro  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repo.items.last.name, 'Pedro');
    expect(find.byType(TextField), findsNothing);
  });
  testWidgets('deletion needs confirmation and clears selected phone only',
      (tester) async {
    repo.phone = 'a';
    await mount(tester, const StoreSellersSheet());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Ana María Rodríguez'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(repo.items, hasLength(2));
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.items, hasLength(2));
    await tester.tap(find.byTooltip('Opciones de Ana María Rodríguez'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(repo.items, hasLength(1));
    expect(repo.phone, isNull);
    expect(repo.assigned, 'a');
  });
  testWidgets('assignment race locks the control and never retries',
      (tester) async {
    repo.assignmentFailure = const SellerFailure(SellerFailureReason.locked);
    var refreshes = 0;
    await mount(
        tester,
        OfferSellerControl(
            offerId: 'o',
            seller: repo.items.first,
            canChange: true,
            onChanged: () => refreshes++));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar vendedor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('José Pérez'));
    await tester.pumpAndSettle();
    expect(repo.writes, 1);
    expect(refreshes, 1);
    expect(find.text('Cambiar vendedor'), findsNothing);
    expect(find.text('La compra ya se realizó. No puedes cambiar el vendedor.'),
        findsOneWidget);
  });
  testWidgets(
      'slow assignment stays alive across frames and does not change phone choice',
      (tester) async {
    repo.phone = 'a';
    repo.assignmentPending = Completer<Either<Failure, void>>();
    await mount(
        tester,
        OfferSellerControl(
            offerId: 'o',
            seller: repo.items.first,
            canChange: true,
            onChanged: () {}));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar vendedor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sin vendedor'));
    await tester.pumpAndSettle();
    expect(find.text('Guardando…'), findsOneWidget);
    repo.assignmentPending!.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Sin vendedor'), findsOneWidget);
    expect(repo.phone, 'a');
    expect(repo.writes, 1);
  });
  testWidgets(
      'unavailable assignment clears matching phone choice and shows recovery',
      (tester) async {
    repo.phone = 'b';
    repo.assignmentFailure =
        const SellerFailure(SellerFailureReason.notAvailable);
    await mount(
        tester,
        OfferSellerControl(
            offerId: 'o',
            seller: repo.items.first,
            canChange: true,
            onChanged: () {}));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar vendedor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('José Pérez'));
    await tester.pumpAndSettle();
    expect(repo.phone, isNull);
    expect(repo.writes, 1);
    expect(repo.assigned, 'a');
    expect(find.textContaining('Selecciona otro'), findsOneWidget);
  });
  testWidgets('deleted seller stays visible in a locked past sale',
      (tester) async {
    await mount(
        tester,
        OfferSellerControl(
            offerId: 'o',
            seller: const StoreSeller(id: 'old', name: 'Ana', deleted: true),
            canChange: false,
            onChanged: () {}));
    await tester.pumpAndSettle();
    expect(find.text('Ana · Eliminado'), findsOneWidget);
    expect(find.text('Cambiar vendedor'), findsNothing);
  });
}
