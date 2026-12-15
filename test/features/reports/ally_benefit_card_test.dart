import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/di/ally_benefits_dependencies.dart';
import 'package:guiautomotriz_mobile/features/reports/domain/entities/ally_benefits.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/provider_dashboard/ally_benefit_card.dart';
import 'package:guiautomotriz_mobile/shared/widgets/guia_ally_badge.dart';

class _Months implements AllyBenefitsRepository {
  final Future<CurrentAllyMonth> Function() load;
  final Future<void> Function(AllyInvitation)? accept;
  _Months(this.load, {this.accept});
  @override
  Future<void> acceptInvitation(AllyInvitation invitation) =>
      accept!(invitation);
  @override
  Future<CurrentAllyMonth> currentMonth() => load();
}

const december = CurrentAllyMonth(
    period: '2026-12',
    refreshAfter: Duration(seconds: 3),
    benefit: AllyBenefit(baseUsd: '300.00', rewardUsd: '9.00', purchases: 2));
const january = CurrentAllyMonth(
    period: '2027-01',
    refreshAfter: Duration(days: 31),
    benefit: AllyBenefit(baseUsd: '0.00', rewardUsd: '0.00', purchases: 0));
Widget _app(_Months repository, {bool invitationOnly = false}) => ProviderScope(
    overrides: [allyBenefitsRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.7),
              disableAnimations: true,
            ),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: AllyBenefitCard(invitationOnly: invitationOnly)))));

const invited = CurrentAllyMonth(
    period: '2027-01',
    refreshAfter: Duration(days: 3),
    benefit: null,
    invitation: AllyInvitation(
        id: 'i1',
        termsVersion: 'v1',
        text: 'Contrato de adhesión\nCLÁUSULA PRIMERA'));

void main() {
  testWidgets('posponer no acepta y un doble toque solo confirma una vez',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final completer = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(_app(_Months(
        () async => calls == 0 ? invited : january, accept: (invitation) {
      expect(invitation.termsVersion, 'v1');
      calls++;
      return completer.future;
    })));
    await tester.pumpAndSettle();
    expect(find.text('3 % Cashback'), findsNothing);
    await tester.tap(find.text('Ver términos y unirme'));
    await tester.pumpAndSettle();
    expect(find.text('Contrato de adhesión'), findsOneWidget);
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.text('Ver términos y unirme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar y unirme'));
    await tester.tap(find.text('Aceptar y unirme'));
    await tester.pump();
    expect(calls, 1);
    completer.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ver términos y unirme'), findsNothing);
    expect(find.text('3 % Cashback'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('al fallar la aceptación se consulta el estado actualizado',
      (tester) async {
    var reads = 0;
    await tester.pumpWidget(_app(_Months(() async {
      reads++;
      return invited;
    }, accept: (_) async => throw Exception('expired'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver términos y unirme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar y unirme'));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.textContaining('No pudimos confirmar'), findsOneWidget);
    expect(find.text('Ver términos y unirme'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'en Inicio solo se muestra la invitación, incluso al reanudar la lectura',
      (tester) async {
    var accepted = false;
    var reads = 0;
    await tester.pumpWidget(_app(
        _Months(() async {
          reads++;
          return accepted ? january : invited;
        }, accept: (_) async {
          accepted = true;
        }),
        invitationOnly: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver términos y unirme'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar y unirme'));
    await tester.pumpAndSettle();
    expect(reads, 3);
    expect(accepted, isTrue);
    expect(find.text('Ver términos y unirme'), findsNothing);
    expect(find.text('3 % Cashback'), findsNothing);
    expect(find.textContaining('Ya eres Aliado GUIA'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final width in [320.0, 480.0]) {
    testWidgets('refleja solo el mes vigente con ancho $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var calls = 0;
      await tester.pumpWidget(
          _app(_Months(() async => ++calls == 1 ? december : january)));
      await tester.pumpAndSettle();
      expect(find.text('USD 9,00'), findsOneWidget);
      expect(find.text('Diciembre de 2026'), findsOneWidget);
      expect(find.text('3 % Cashback'), findsOneWidget);
      expect(find.text('Último día del mes'), findsOneWidget);
      expect(
          find.text(
              'Sigue comprando en GuIA para aumentar tu devolución del mes.'),
          findsOneWidget);
      expect(find.byType(ButtonStyleButton), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Enero de 2027'), findsOneWidget);
      expect(find.text('USD 9,00'), findsNothing);
      expect(find.text('0 compras entregadas'), findsOneWidget);
      expect(find.text('3 % Cashback'), findsOneWidget);
      expect(find.text('Cierra en 31 días'), findsOneWidget);
      expect(
          find.text(
              'Cada compra entregada suma un 3 % directo a tu devolución mensual.'),
          findsOneWidget);
      expect(calls, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('muestra días restantes y singular con 1 compra sin overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(_Months(() async => const CurrentAllyMonth(
        period: '2026-11',
        refreshAfter: Duration(days: 5),
        benefit:
            AllyBenefit(baseUsd: '100.00', rewardUsd: '3.00', purchases: 1)))));
    await tester.pumpAndSettle();

    expect(find.text('Noviembre de 2026'), findsOneWidget);
    expect(find.text('1 compra entregada'), findsOneWidget);
    expect(find.text('Cierra en 5 días'), findsOneWidget);
    expect(
        find.text(
            'Sigue comprando en GuIA para aumentar tu devolución del mes.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('GuiaAllyBadge muestra texto exacto sin overflow en escala alta',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.7)),
                child: Align(
                    alignment: Alignment.topLeft, child: GuiaAllyBadge())))));
    await tester.pumpAndSettle();

    expect(find.text('Aliado GUIA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('descarta el mes que venció mientras viajaba la respuesta',
      (tester) async {
    final previous = Completer<CurrentAllyMonth>();
    final current = Completer<CurrentAllyMonth>();
    var calls = 0;
    await tester.pumpWidget(
        _app(_Months(() => ++calls == 1 ? previous.future : current.future)));

    await tester.pump(const Duration(seconds: 4));
    previous.complete(december);
    await tester.pump();
    expect(calls, 2);
    expect(find.text('Diciembre de 2026'), findsNothing);
    expect(find.text('USD 9,00'), findsNothing);
    current.complete(january);
    await tester.pumpAndSettle();
    expect(find.text('Enero de 2027'), findsOneWidget);

    await tester.pump(const Duration(days: 20));
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('una respuesta válida conserva su plazo desde la petición',
      (tester) async {
    final previous = Completer<CurrentAllyMonth>();
    var calls = 0;
    await tester.pumpWidget(_app(
        _Months(() async => ++calls == 1 ? await previous.future : january)));
    await tester.pump(const Duration(seconds: 2));
    previous.complete(december);
    await tester.pumpAndSettle();
    expect(find.text('Diciembre de 2026'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Enero de 2027'), findsOneWidget);
    expect(find.text('USD 9,00'), findsNothing);
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dos respuestas vencidas permiten reintentar sin sondeo continuo',
      (tester) async {
    final requests = <Completer<CurrentAllyMonth>>[];
    await tester.pumpWidget(_app(_Months(() {
      final request = Completer<CurrentAllyMonth>();
      requests.add(request);
      return request.future;
    })));
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.pump(const Duration(seconds: 4));
      requests[attempt].complete(december);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Reintentar consulta de Aliados GUIA'), findsOneWidget);
    expect(find.text('USD 9,00'), findsNothing);
    await tester.pump(const Duration(days: 31));
    expect(requests, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('carga, reintenta un error y oculta la tarjeta sin membresía',
      (tester) async {
    final initial = Completer<CurrentAllyMonth>();
    var calls = 0;
    await tester.pumpWidget(_app(_Months(() async => ++calls == 1
        ? await initial.future
        : const CurrentAllyMonth(
            period: '2026-12',
            refreshAfter: Duration(days: 5),
            benefit: null))));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    initial.completeError(Exception('sin conexión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reintentar consulta de Aliados GUIA'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.textContaining('Aliados GUIA'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
