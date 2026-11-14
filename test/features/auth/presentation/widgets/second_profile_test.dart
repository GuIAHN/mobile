import 'package:guiautomotriz_mobile/core/composition/profile_setup_integration.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/widgets/unapproved_overlay.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/providers/home_providers.dart';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/specialty.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/entities/store_coverage_config.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/widgets/second_profile_sheet.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/widgets/account_profiles_card.dart';
import 'package:guiautomotriz_mobile/shared/catalog/domain/entities/category_node.dart';
import 'package:guiautomotriz_mobile/shared/catalog/presentation/providers/catalog_providers.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/brand.dart';
import 'package:guiautomotriz_mobile/shared/vehicles/presentation/providers/vehicle_providers.dart';
import '../providers/profile_switch_test.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(() {
    registerFallbackValue(const StoreCoverageConfig(
        servesAllBrands: true,
        brandIds: [],
        sparePartsTypes: ['ORIGINAL'],
        subcategoryIds: ['part']));
  });
  setUpAll(qa.loadQaFonts);
  late MockProfiles repo;
  late ProfileTransportGate gate;
  late ProfileAuthHarness auth;
  late GlobalKey captureKey;
  const storeOnly = AccountProfiles(active: UserRole.store, storeId: 's');
  const workshopOnly =
      AccountProfiles(active: UserRole.workshop, workshopId: 'w');
  const both =
      AccountProfiles(active: UserRole.store, storeId: 's', workshopId: 'w');
  setUp(() {
    repo = MockProfiles();
    gate = ProfileTransportGate();
    captureKey = GlobalKey();
  });
  tearDown(() => gate.dispose());
  Future<void> open(WidgetTester tester,
      {UserRole target = UserRole.workshop,
      double scale = 1,
      bool approved = true,
      bool modal = false}) async {
    final user = storeUser.copyWith(
        role: target.isWorkshop ? UserRole.store : UserRole.workshop,
        approved: approved,
        profiles: target.isWorkshop ? storeOnly : workshopOnly);
    auth = ProfileAuthHarness(profiles: repo, gate: gate, user: user);
    when(repo.getProfiles).thenAnswer(
        (_) async => Right(target.isWorkshop ? storeOnly : workshopOnly));
    await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => auth),
          profilesRepositoryProvider.overrideWithValue(repo),
          specialtiesProvider.overrideWith((ref) async =>
              const [Specialty(id: 'specialty', name: 'Frenos')]),
          categoryTreeProvider.overrideWith((ref) async => const [
                CategoryNode(id: 'root', name: 'Motor', children: [
                  CategoryNode(id: 'part', name: 'Cárter', parentId: 'root')
                ])
              ]),
          brandsProvider.overrideWith((ref) async =>
              const [Brand(id: 'brand', name: 'Toyota', brandType: 'CAR')]),
        ],
        child: RepaintBoundary(
            key: captureKey,
            child: ProfileSetupIntegration(
                child: MaterialApp(
                    theme: AppTheme.light(),
                    debugShowCheckedModeBanner: false,
                    builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(scale),
                            disableAnimations: true,
                            padding:
                                const EdgeInsets.only(top: 44, bottom: 34)),
                        child: child!),
                    home: Scaffold(
                        body: modal
                            ? const AccountProfilesCard()
                            : SafeArea(
                                child: SecondProfileSheet(
                                    target: target, userId: 'u1'))))))));
    await tester.pumpAndSettle();
    if (modal) {
      await tester.tap(find.byKey(const Key('create-second-profile')));
      await tester.pumpAndSettle();
    }
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.byKey(const Key('submit-second-profile'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'created profile confirmation wraps content at bottom: $width, ${scale}x',
          (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        when(() => repo.addWorkshop(
                description: any(named: 'description'),
                specialtyIds: any(named: 'specialtyIds')))
            .thenAnswer((_) async => const Right(both));
        await open(tester, scale: scale, modal: true);
        final form = tester.getRect(find.byType(SecondProfileSheet));
        await submit(tester);
        final confirmation = tester.getRect(find.byType(SecondProfileSheet));
        expect(find.text('Taller creado'), findsOneWidget);
        expect(auth.state.user!.role, UserRole.store);
        expect(confirmation.bottom, closeTo(form.bottom, 1));
        if (scale == 1) {
          expect(confirmation.height, lessThan(form.height - 48));
          final lastAction = tester
              .getRect(find.widgetWithText(TextButton, 'Cambiar a taller'));
          expect(
              confirmation.bottom - lastAction.bottom, lessThanOrEqualTo(80));
        }
        await tester.ensureVisible(find.text('Cambiar a taller'));
        await tester.pumpAndSettle();
        expect(
            tester
                .getSize(find.byKey(const Key('submit-second-profile')))
                .height,
            greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
        await qa.capture(
            tester, captureKey, 'created-profile-bottom-$width-${scale}x');
        await tester.ensureVisible(find.text('Seguir como tienda'));
        await tester.tap(find.text('Seguir como tienda'));
        await tester.pumpAndSettle();
        expect(find.byType(SecondProfileSheet), findsNothing);
        expect(auth.state.user!.role, UserRole.store);
      });
    }
  }

  for (final role in [
    UserRole.store,
    UserRole.workshop,
    UserRole.consumer,
    UserRole.mechanic
  ]) {
    testWidgets('second profile entry follows availability for $role',
        (tester) async {
      auth = ProfileAuthHarness(
          profiles: repo,
          gate: gate,
          user: storeUser.copyWith(
              role: role,
              profiles: role.isWorkshop ? workshopOnly : storeOnly));
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authProvider.overrideWith((ref) => auth),
            profilesRepositoryProvider.overrideWithValue(repo)
          ],
          child: ProfileSetupIntegration(
              child: MaterialApp(
                  theme: AppTheme.light(),
                  home: const Scaffold(body: AccountProfilesCard())))));
      await tester.pumpAndSettle();
      if (role.isStore || role.isWorkshop) {
        expect(find.text(role.isStore ? 'Crear taller' : 'Crear tienda'),
            findsOneWidget);
      } else {
        expect(find.byKey(const Key('create-second-profile')), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final switchNow in [false, true]) {
    testWidgets(
        'creation from Profile ${switchNow ? 'switches explicitly' : 'keeps active store'}',
        (tester) async {
      auth = ProfileAuthHarness(
          profiles: repo,
          gate: gate,
          user: storeUser.copyWith(profiles: storeOnly));
      when(repo.getProfiles).thenAnswer((_) async => const Right(storeOnly));
      when(() => repo.addWorkshop(
              description: any(named: 'description'),
              specialtyIds: any(named: 'specialtyIds')))
          .thenAnswer((_) async => const Right(both));
      when(() => repo.switchProfile(UserRole.workshop, 'u1')).thenAnswer(
          (_) async => Right(storeUser.copyWith(
              role: UserRole.workshop,
              profiles: const AccountProfiles(
                  active: UserRole.workshop, storeId: 's', workshopId: 'w'))));
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authProvider.overrideWith((ref) => auth),
            profilesRepositoryProvider.overrideWithValue(repo),
            specialtiesProvider.overrideWith((ref) async => const [])
          ],
          child: ProfileSetupIntegration(
              child: MaterialApp(
                  theme: AppTheme.light(),
                  home: const Scaffold(body: AccountProfilesCard())))));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('create-second-profile')));
      await tester.pumpAndSettle();
      await submit(tester);
      expect(auth.state.user!.role, UserRole.store);
      final action =
          find.text(switchNow ? 'Cambiar a taller' : 'Seguir como tienda');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.byType(SecondProfileSheet), findsNothing);
      expect(auth.state.user!.role,
          switchNow ? UserRole.workshop : UserRole.store);
      expect(auth.state.user!.id, 'u1');
      expect(auth.state.profileRevision, switchNow ? 1 : 0);
    });
  }

  testWidgets(
      'workshop creation preserves active store, identity and offers an explicit switch',
      (tester) async {
    when(() => repo.addWorkshop(
            description: any(named: 'description'),
            specialtyIds: any(named: 'specialtyIds')))
        .thenAnswer((_) async => const Right(both));
    await open(tester, approved: false);
    await tester.enterText(find.byKey(const Key('second-profile-description')),
        'Servicio de frenos');
    await submit(tester);
    verify(() => repo.addWorkshop(
        description: 'Servicio de frenos', specialtyIds: [])).called(1);
    expect(auth.state.user!.role, UserRole.store);
    expect(auth.state.user!.id, 'u1');
    expect(auth.state.user!.profiles!.hasBoth, isTrue);
    expect(auth.state.profileRevision, 0);
    expect(find.text('Cambiar a taller'), findsOneWidget);
    expect(find.textContaining('pendiente de verificación'), findsOneWidget);
    verifyNever(() => repo.switchProfile(UserRole.workshop, 'u1'));
  });
  testWidgets(
      'failed creation preserves draft and retry queries before duplicating a committed creation',
      (tester) async {
    when(() => repo.addWorkshop(
            description: any(named: 'description'),
            specialtyIds: any(named: 'specialtyIds')))
        .thenAnswer((_) async => const Left(NetworkFailure()));
    await open(tester);
    await tester.enterText(
        find.byKey(const Key('second-profile-description')), 'Mi taller');
    await submit(tester);
    expect(find.text('Mi taller'), findsOneWidget);
    expect(find.byKey(const Key('second-profile-error')), findsOneWidget);
    when(repo.getProfiles).thenAnswer((_) async => const Right(both));
    await submit(tester);
    verify(() => repo.addWorkshop(description: 'Mi taller', specialtyIds: []))
        .called(1);
    expect(auth.state.user!.profiles!.hasBoth, isTrue);
  });
  testWidgets(
      'pending creation disables duplicate submission, closing and fields',
      (tester) async {
    final pending = Completer<Either<Failure, AccountProfiles>>();
    when(() => repo.addWorkshop(
            description: any(named: 'description'),
            specialtyIds: any(named: 'specialtyIds')))
        .thenAnswer((_) => pending.future);
    await open(tester);
    await submit(tester);
    expect(
        tester
            .widget<IconButton>(find.byKey(const Key('close-second-profile')))
            .onPressed,
        isNull);
    expect(
        tester
            .widget<ElevatedButton>(
                find.byKey(const Key('submit-second-profile')))
            .onPressed,
        isNull);
    pending.complete(const Right(both));
    await tester.pumpAndSettle();
  });
  testWidgets(
      'store form requires address, categories, brands and part types and sends their selection',
      (tester) async {
    when(() => repo.addStore(
            address: any(named: 'address'),
            hasDelivery: any(named: 'hasDelivery'),
            coverage: any(named: 'coverage')))
        .thenAnswer((_) async => const Right(AccountProfiles(
            active: UserRole.workshop, storeId: 's', workshopId: 'w')));
    await open(tester, target: UserRole.store);
    expect(
        tester
            .widget<ElevatedButton>(
                find.byKey(const Key('submit-second-profile')))
            .onPressed,
        isNull);
    await tester.enterText(
        find.byKey(const Key('second-profile-address')), 'Av. Principal');
    tester.testTextInput.hide();
    await tester.ensureVisible(find.byKey(const Key('store-category-root')));
    await tester.tap(find.byKey(const Key('store-category-root')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cárter'));
    await tester.pumpAndSettle();
    // Category selections apply immediately; close the native sheet.
    final navigator = Navigator.of(tester.element(find.text('Cárter')));
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('store-brand-brand')));
    await tester.tap(find.byKey(const Key('store-brand-brand')));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(const Key('spare-part-type-ORIGINAL')));
    await tester.tap(find.byKey(const Key('spare-part-type-ORIGINAL')));
    await tester.pumpAndSettle();
    await submit(tester);
    final captured = verify(() => repo.addStore(
            address: 'Av. Principal',
            hasDelivery: false,
            coverage: captureAny(named: 'coverage'))).captured.single
        as StoreCoverageConfig;
    expect(captured.subcategoryIds, ['part']);
    expect(captured.sparePartsTypes, ['ORIGINAL']);
    expect(auth.state.user!.role, UserRole.workshop);
    expect(auth.state.profileRevision, 0);
  });
  for (final width in [320.0, 430.0]) {
    testWidgets('pending account can reach profile completion at $width and 2x',
        (tester) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      auth = ProfileAuthHarness(
          profiles: repo,
          gate: gate,
          user: storeUser.copyWith(approved: false, profiles: storeOnly));
      await tester.pumpWidget(ProviderScope(
          overrides: [authProvider.overrideWith((ref) => auth)],
          child: RepaintBoundary(
              key: captureKey,
              child: ProfileSetupIntegration(
                  child: MaterialApp(
                      theme: AppTheme.light(),
                      builder: (context, child) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                              textScaler: const TextScaler.linear(2),
                              disableAnimations: true,
                              padding:
                                  const EdgeInsets.only(top: 44, bottom: 34)),
                          child: child!),
                      home: const Scaffold(body: UnapprovedOverlay()))))));
      await tester.pumpAndSettle();
      final action = find.text('Completar perfiles');
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await qa.capture(tester, captureKey, 'pending-profile-$width');
      await tester.tap(action);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
          tester.element(find.byType(UnapprovedOverlay)));
      expect(container.read(homeTabProvider), MainNavigationTab.profile);
    });
  }

  for (final width in [320.0, 430.0]) {
    for (final target in [UserRole.store, UserRole.workshop]) {
      testWidgets('create $target fits $width with 2x text and safe areas',
          (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await open(tester, target: target, scale: 2);
        await tester
            .ensureVisible(find.byKey(const Key('submit-second-profile')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
            tester
                .getSize(find.byKey(const Key('submit-second-profile')))
                .height,
            greaterThanOrEqualTo(48));
        await qa.capture(
            tester, captureKey, 'create-profile-${target.name}-$width');
      });
    }
  }
}
