import 'package:flutter_svg/flutter_svg.dart';
import 'dart:async';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/core/theme/app_colors.dart';
import 'package:guiautomotriz_mobile/core/theme/business_profile_pictogram.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:guiautomotriz_mobile/core/session/auth_state.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/widgets/profile_switcher.dart';
import '../providers/profile_switch_test.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    show loadQaFonts, capture;

void main() {
  setUpAll(() async {
    await loadQaFonts();
    for (final asset in [
      'assets/images/profile_store.svg',
      'assets/images/profile_workshop.svg'
    ]) {
      await SvgAssetLoader(asset).loadBytes(null);
    }
  });
  for (final width in [320.0, 430.0]) {
    for (final stage in [
      'loading',
      'error',
      'empty',
      'data',
      'transition-error'
    ]) {
      testWidgets(
          '$stage at $width with 2x text, safe areas and reduced motion',
          (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = MockProfiles();
        final gate = ProfileTransportGate();
        addTearDown(gate.dispose);
        final pending = Completer<Either<Failure, AccountProfiles>>();
        when(repository.getProfiles).thenAnswer((_) => pending.future);
        final auth = ProfileAuthHarness(profiles: repository, gate: gate);
        if (stage == 'transition-error') {
          auth.replaceState(auth.state.copyWith(
              profileTransition: ProfileTransition.failed,
              profileError: 'Sin conexión a internet.'));
        }
        final key = GlobalKey();
        await tester.pumpWidget(ProviderScope(
            overrides: [
              authProvider.overrideWith((ref) => auth),
              profilesRepositoryProvider.overrideWithValue(repository),
            ],
            child: RepaintBoundary(
                key: key,
                child: MaterialApp(
                  theme: AppTheme.light(),
                  debugShowCheckedModeBanner: false,
                  builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                          textScaler: const TextScaler.linear(2),
                          disableAnimations: true,
                          padding: const EdgeInsets.only(top: 30, bottom: 24)),
                      child: child!),
                  home: Scaffold(
                      body: stage == 'transition-error'
                          ? const ProfileTransitionView()
                          : const ProfileSelectorDialog()),
                ))));
        await tester.pump();
        if (stage != 'loading') {
          pending.complete(stage == 'error'
              ? const Left(NetworkFailure())
              : Right(AccountProfiles(
                  active: UserRole.store,
                  storeId: 's1',
                  workshopId: stage == 'empty' ? null : 'w1')));
          await tester.pumpAndSettle();
        }
        if (stage == 'data') {
          await tester.runAsync(vg.waitForPendingDecodes);
          await tester.pumpAndSettle();
          expect(find.text('Tienda'), findsOneWidget);
          expect(find.text('Activo'), findsOneWidget);
          expect(find.text('Sin verificar'), findsOneWidget);
          expect(find.text('Cambiar'), findsNothing);
          expect(find.text('Taller pendiente de verificación'), findsNothing);
          expect(find.byType(BusinessProfilePictogram), findsNWidgets(2));
          final store =
              tester.getRect(find.byKey(const Key('select-profile-store')));
          final workshop =
              tester.getRect(find.byKey(const Key('select-profile-workshop')));
          expect(store.top, closeTo(workshop.top, 1));
          expect(store.height, closeTo(workshop.height, 1));
          expect(store.right, lessThan(workshop.left));
          final scroll = find.descendant(
              of: find.byType(ProfileSelectorDialog),
              matching: find.byType(SingleChildScrollView));
          await tester.drag(scroll, const Offset(0, -230));
          await tester.pumpAndSettle();
        }
        for (final button in tester.widgetList<ButtonStyleButton>(
            find.byWidgetPredicate((widget) => widget is ButtonStyleButton))) {
          final element = find.byWidget(button);
          if (tester.getSize(element).height > 0) {
            expect(tester.getSize(element).height, greaterThanOrEqualTo(48));
          }
        }
        expect(tester.takeException(), isNull);
        await capture(tester, key, 'phase3-$stage-${width.toInt()}');
      });
    }
  }
  for (final role in [UserRole.store, UserRole.workshop]) {
    for (final width in [320.0, 430.0]) {
      testWidgets('pictograms with normal text: $role at $width',
          (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = MockProfiles();
        final gate = ProfileTransportGate();
        addTearDown(gate.dispose);
        final auth = ProfileAuthHarness(
            profiles: repository,
            gate: gate,
            user: storeUser.copyWith(role: role));
        when(repository.getProfiles).thenAnswer((_) async => Right(
            AccountProfiles(
                active: role,
                storeId: 's1',
                workshopId: 'w1',
                workshopVerified: true)));
        final key = GlobalKey();
        await tester.pumpWidget(ProviderScope(
            overrides: [
              authProvider.overrideWith((ref) => auth),
              profilesRepositoryProvider.overrideWithValue(repository),
            ],
            child: RepaintBoundary(
                key: key,
                child: MaterialApp(
                    theme: AppTheme.light(),
                    debugShowCheckedModeBanner: false,
                    home: const Scaffold(body: ProfileSelectorDialog())))));
        await tester.pumpAndSettle();
        await tester.runAsync(vg.waitForPendingDecodes);
        await tester.pumpAndSettle();
        expect(find.byType(BusinessProfilePictogram), findsNWidgets(2));
        final store =
            tester.getRect(find.byKey(const Key('select-profile-store')));
        final workshop =
            tester.getRect(find.byKey(const Key('select-profile-workshop')));
        expect(store.top, closeTo(workshop.top, 1));
        expect(store.height, closeTo(workshop.height, 1));
        expect(tester.getSize(find.byTooltip('Cerrar perfiles')).shortestSide,
            greaterThanOrEqualTo(48));
        expect(store.height, greaterThanOrEqualTo(80));
        expect(
            store.height,
            lessThanOrEqualTo(Platform.environment.containsKey('SPRINT1_QA_DIR')
                ? 100
                : 160));
        expect(find.text('Cambiar'), findsNothing);
        expect(find.text('Verificado'), findsOneWidget);
        expect(find.text('Taller verificado'), findsNothing);
        final activeChoice = find.byKey(Key('select-profile-${role.name}'));
        final activeSurface = tester.widget<Material>(find
            .ancestor(of: activeChoice, matching: find.byType(Material))
            .first);
        expect(activeSurface.color, AppColors.surface);
        final border = (activeSurface.shape! as RoundedRectangleBorder).side;
        expect(border.color, AppColors.profileBadge);
        for (final picture
            in find.byType(BusinessProfilePictogram).evaluate()) {
          expect(tester.getSize(find.byWidget(picture.widget)),
              const Size(32, 32));
        }
        final storePicture = find.descendant(
            of: find.byKey(const Key('select-profile-store')),
            matching: find.byType(BusinessProfilePictogram));
        expect(tester.getRect(storePicture).right,
            lessThan(tester.getRect(find.text('Tienda')).left));
        expect(tester.takeException(), isNull);
        await capture(tester, key, 'profile-pictograms-${role.name}-$width');
      });
    }
  }

  testWidgets(
      'choosing an icon returns its profile without switching implicitly',
      (tester) async {
    final repository = MockProfiles();
    final gate = ProfileTransportGate();
    addTearDown(gate.dispose);
    final auth = ProfileAuthHarness(profiles: repository, gate: gate);
    when(repository.getProfiles).thenAnswer((_) async => const Right(
        AccountProfiles(
            active: UserRole.store, storeId: 's1', workshopId: 'w1')));
    UserRole? selected;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => auth),
          profilesRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
                body: Builder(
              builder: (context) => TextButton(
                  onPressed: () async {
                    selected = await showDialog<UserRole>(
                        context: context,
                        builder: (_) => const ProfileSelectorDialog());
                  },
                  child: const Text('Cambiar perfil')),
            )))));
    await tester.tap(find.text('Cambiar perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('select-profile-workshop')));
    await tester.pumpAndSettle();
    expect(selected, UserRole.workshop);
    expect(auth.state.user!.role, UserRole.store);
    verifyNever(() => repository.switchProfile(UserRole.workshop, 'u1'));
  });
}
