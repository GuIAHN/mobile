import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/env.dart';
import '../../../core/domain/enums/part_type.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/photos/request_photo_gallery.dart';
import '../data/public_request_reader.dart';
import '../domain/shared_request.dart';

final publicRequestReaderProvider =
    Provider.autoDispose<SharedRequestReader>((ref) {
  final reader = PublicRequestReader(Env.baseUrl);
  ref.onDispose(reader.close);
  return reader;
});

class SharedRequestPage extends ConsumerStatefulWidget {
  const SharedRequestPage({required this.token, super.key});
  final String token;
  @override
  ConsumerState<SharedRequestPage> createState() => _SharedRequestPageState();
}

class _SharedRequestPageState extends ConsumerState<SharedRequestPage>
    with WidgetsBindingObserver {
  late Future<SharedRequest> _result;
  int _page = 1;

  void _load() {
    _result =
        ref.read(publicRequestReaderProvider).read(widget.token, page: _page);
    // A locally invalid token (or an immediate network failure) can complete
    // before Flutter's next frame subscribes. FutureBuilder still receives
    // the original error and renders its specific message.
    _result.ignore();
  }

  void _go(int page) => setState(() {
        _page = page;
        _load();
      });
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didUpdateWidget(covariant SharedRequestPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token) {
      _page = 1;
      _load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _go(_page);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(publicRequestReaderProvider);
    return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
            backgroundColor: AppColors.surface,
            title: Text('Solicitud compartida', style: AppTypography.h2)),
        body: SafeArea(
            child: FutureBuilder<SharedRequest>(
                future: _result,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                        child: CircularProgressIndicator(
                            semanticsLabel: 'Cargando solicitud'));
                  }
                  if (!snapshot.hasData) {
                    final problem = snapshot.error;
                    final message = switch (problem) {
                      SharedRequestProblem.unavailable =>
                        'Este enlace ya no está disponible. Puede haber sido desactivado. Pide a quien lo compartió un enlace vigente.',
                      SharedRequestProblem.busy =>
                        'Hay demasiadas consultas. Espera un momento e inténtalo de nuevo.',
                      SharedRequestProblem.connection =>
                        'No se pudo conectar con GuIA. Comprueba tu conexión e inténtalo de nuevo.',
                      _ => 'No se pudo cargar la solicitud en este momento.',
                    };
                    return Center(
                        child: SingleChildScrollView(
                            padding: const EdgeInsets.all(AppSpacing.xl2),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const AppLineIcon(AppIcons.link),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(message,
                                      style: AppTypography.body,
                                      textAlign: TextAlign.center),
                                  if (problem !=
                                      SharedRequestProblem.unavailable)
                                    TextButton(
                                        onPressed: () => _go(_page),
                                        child: const Text('Reintentar')),
                                ])));
                  }
                  final data = snapshot.requireData;
                  return Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: ListView(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              children: [
                                _Section(children: [
                                  Text('SOLO LECTURA',
                                      style: AppTypography.overline),
                                  Text(data.title, style: AppTypography.h1),
                                  Text(data.vehicle,
                                      style: AppTypography.title),
                                  Text(
                                      [
                                        if (data.category != null)
                                          data.category!,
                                        '${data.quantity} ${data.quantity == 1 ? "unidad" : "unidades"}',
                                        if (data.partType != null)
                                          partTypeLabelFromApi(data.partType!)
                                      ].join(' · '),
                                      style: AppTypography.body),
                                  Text(_status(data.status),
                                      style: AppTypography.label),
                                  if (data.expiresAt != null)
                                    Text(
                                        'Vencimiento: ${Formatters.localDate(data.expiresAt!, withTime: true)}',
                                        style: AppTypography.bodySm),
                                  if (data.description?.trim().isNotEmpty ??
                                      false)
                                    Text(data.description!,
                                        style: AppTypography.body),
                                  if (data.photos.isNotEmpty)
                                    RequestPhotoGallery(urls: data.photos),
                                ]),
                                const SizedBox(height: AppSpacing.xl2),
                                Semantics(
                                    header: true,
                                    child: Text('Cotizaciones (${data.total})',
                                        style: AppTypography.h2)),
                                const SizedBox(height: AppSpacing.sm),
                                if (data.total == 0)
                                  Text('Todavía no hay cotizaciones.',
                                      style: AppTypography.body),
                                for (final quote in data.quotes)
                                  Padding(
                                      padding: const EdgeInsets.only(
                                          bottom: AppSpacing.md),
                                      child: _Quote(quote)),
                                if (data.page > 1 || data.hasNext)
                                  Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        TextButton(
                                            onPressed: data.page > 1
                                                ? () => _go(data.page - 1)
                                                : null,
                                            child: const Text('Anterior')),
                                        Text('Página ${data.page}',
                                            style: AppTypography.meta),
                                        TextButton(
                                            onPressed: data.hasNext
                                                ? () => _go(data.page + 1)
                                                : null,
                                            child: const Text('Siguiente')),
                                      ]),
                                TextButton.icon(
                                    onPressed: () => _go(_page),
                                    icon: const AppLineIcon(AppIcons.retry),
                                    label: const Text('Actualizar solicitud')),
                              ])));
                })));
  }
}

String _status(String value) => switch (value) {
      'OPEN' => 'Abierta',
      'CLOSED' => 'Cerrada',
      'EXPIRED' => 'Vencida',
      'CANCELED' || 'CANCELLED' => 'Cancelada',
      _ => 'Estado no disponible',
    };

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
      child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              children[i]
            ],
          ])));
}

class _Quote extends StatelessWidget {
  const _Quote(this.quote);
  final SharedQuote quote;
  @override
  Widget build(BuildContext context) {
    final q = quote;
    return _Section(children: [
      Text(q.alias, style: AppTypography.title),
      if (q.brand != null) Text(q.brand!, style: AppTypography.bodySm),
      Text(
          [
            '${q.quantity} ${q.quantity == 1 ? "unidad" : "unidades"}',
            if (q.unitPrice != null)
              '${Formatters.currency(q.unitPrice!)} por unidad'
          ].join(' · '),
          style: AppTypography.bodySm),
      Text('Repuestos: ${Formatters.currency(q.subtotal)}',
          style: AppTypography.body),
      Text(
          q.delivery == null
              ? 'Retiro en tienda'
              : q.delivery == 0
                  ? 'Envío gratis'
                  : 'Envío: ${Formatters.currency(q.delivery!)}',
          style: AppTypography.body),
      Text('Total: ${Formatters.currency(q.total)} USD',
          style: AppTypography.title),
      if (q.historical) Text('Cotización histórica', style: AppTypography.meta),
      if (q.changed)
        Text('La solicitud cambió después de esta cotización.',
            style: AppTypography.bodySm),
    ]);
  }
}
