import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/di/session_dependencies.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/session/auth_state.dart';
import 'package:guiautomotriz_mobile/core/session/session_generation_provider.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/provider_profile/domain/entities/appointment_contact.dart';
import 'package:guiautomotriz_mobile/features/provider_profile/domain/usecases/get_appointment_contact_usecase.dart';
import 'package:guiautomotriz_mobile/features/provider_profile/presentation/providers/provider_profile_providers.dart';
import 'package:guiautomotriz_mobile/features/provider_profile/presentation/widgets/appointment_action.dart';
import 'package:mocktail/mocktail.dart';

import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    show loadQaFonts, capture;

class _GetContact extends Mock implements GetAppointmentContactUseCase {}

void main() {
  setUpAll(loadQaFonts);
  const mechanic = User(
    id: 'mechanic',
    name: 'Andrés',
    email: 'mecanico@example.invalid',
    role: UserRole.mechanic,
  );
  const contact = AppointmentContact(
    name: 'Andrés Díaz',
    email: 'citas+prueba@example.invalid',
    document: 'V-00123456',
    phone: '04120000000',
  );
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  final action = find.text('Quiero agendar una cita para Aliados GuIA');
  final confirm = find.text('Abrir formulario');
  late _GetContact getContact;
  late List<MethodCall> launches;
  late GlobalKey surface;
  var openBrowser = true;

  Future<void> render(WidgetTester tester, User user,
      {double width = 390, double scale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 740);
    addTearDown(tester.view.reset);
    launches = [];
    openBrowser = true;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (call) async {
      launches.add(call);
      return openBrowser;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
    getContact = _GetContact();
    surface = GlobalKey();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionStateProvider.overrideWithValue(
          AuthState(status: AuthStatus.authenticated, user: user),
        ),
        getAppointmentContactUseCaseProvider.overrideWithValue(getContact),
      ],
      child: RepaintBoundary(
        key: surface,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
              padding: const EdgeInsets.symmetric(vertical: 24),
            ),
            child: child!,
          ),
          home: Scaffold(body: SafeArea(child: AppointmentAction(user: user))),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    verifyZeroInteractions(getContact);
  }

  testWidgets('cancel never launches, missing document is left for the user',
      (tester) async {
    await render(tester, mechanic);
    when(() => getContact(mechanic)).thenAnswer((_) async => const Right(
          AppointmentContact(
              name: 'Prueba', email: 'prueba@example.invalid', document: null),
        ));
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.textContaining('Completa la cédula y el teléfono'),
        findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(launches, isEmpty);
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    final link = Uri.parse(launches.single.arguments['url'] as String);
    expect(link.queryParameters.containsKey('entry.525113615'), isFalse);
    expect(link.queryParameters.containsKey('entry.1966455391'), isFalse);
  });

  testWidgets('ignores duplicate taps and responses from a previous session',
      (tester) async {
    await render(tester, mechanic);
    final pending = Completer<Either<Failure, AppointmentContact>>();
    when(() => getContact(mechanic)).thenAnswer((_) => pending.future);
    await tester.tap(action);
    await tester.tap(action);
    await tester.pump();
    verify(() => getContact(mechanic)).called(1);
    expect(find.text('Preparando formulario…'), findsOneWidget);
    final container =
        ProviderScope.containerOf(tester.element(action), listen: false);
    container.read(sessionGenerationProvider.notifier).state++;
    pending.complete(const Right(contact));
    await tester.pumpAndSettle();
    expect(confirm, findsNothing);
    expect(launches, isEmpty);
  });

  testWidgets('profile timeouts and browser failures allow a retry',
      (tester) async {
    await render(tester, mechanic);
    when(() => getContact(mechanic))
        .thenAnswer((_) async => const Left(TimeoutFailure()));
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.textContaining('No pudimos cargar'), findsOneWidget);
    expect(launches, isEmpty);
    when(() => getContact(mechanic))
        .thenAnswer((_) async => const Right(contact));
    openBrowser = false;
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
        find.textContaining('No pudimos abrir Google Forms'), findsOneWidget);
    openBrowser = true;
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(launches.length, 2);
    expect(find.textContaining('No pudimos'), findsNothing);
  });

  for (final workshop in [false, true]) {
    testWidgets(
        'confirms the current profile before opening Forms, workshop: $workshop',
        (tester) async {
      final user =
          workshop ? mechanic.copyWith(role: UserRole.workshop) : mechanic;
      final data = workshop
          ? const AppointmentContact(
              name: 'Taller & Cía. #4',
              email: 'taller+uno@example.invalid',
              document: 'J-012345678',
              phone: '+58 212-0000000',
            )
          : contact;
      await render(tester, user,
          width: workshop ? 320 : 430, scale: workshop ? 2 : 1);
      when(() => getContact(user)).thenAnswer((_) async => Right(data));
      expect(
          tester.getSize(find.byKey(const Key('profile-appointment'))).height,
          greaterThanOrEqualTo(48));
      await capture(tester, surface, 'boton-cita-${user.role.value}');
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Cita para Aliados GuIA'), findsOneWidget);
      expect(find.textContaining(workshop ? 'el RIF' : 'la cédula'),
          findsOneWidget);
      expect(find.textContaining('el correo y el teléfono'), findsOneWidget);
      expect(launches, isEmpty);
      await capture(tester, surface, 'cita-${user.role.value}');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final args = launches.single.arguments as Map;
      expect(launches.single.method, 'launch');
      expect(args['useWebView'], false);
      expect(args['useSafariVC'], false);
      final link = Uri.parse(args['url'] as String);
      expect(link.origin, 'https://docs.google.com');
      expect(link.path,
          '/forms/d/e/1FAIpQLSfesZMKoifVNK0pdNryrX4ykc45T8RUHuoQ5Csf8-WAK7FjUw/viewform');
      expect(link.queryParameters, {
        'usp': 'pp_url',
        'entry.1000976099': data.name,
        'entry.173553093': data.email,
        'entry.525113615': data.document,
        'entry.1966455391': data.phone,
      });
    });
  }
}
