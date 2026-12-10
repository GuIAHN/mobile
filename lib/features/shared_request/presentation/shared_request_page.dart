import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/received_searches_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/photos/request_photo_gallery.dart';
import '../domain/shared_request.dart';
import 'shared_quote_card.dart';
import 'shared_request_failure.dart';
import 'shared_request_summary.dart';

class SharedRequestPage extends ConsumerStatefulWidget {
  const SharedRequestPage({required this.requestId, super.key});
  final String requestId;
  @override
  ConsumerState<SharedRequestPage> createState() => _SharedRequestPageState();
}

class _SharedRequestPageState extends ConsumerState<SharedRequestPage>
    with WidgetsBindingObserver {
  late Future<SharedRequest> _result;
  int _page = 1;

  void _load() {
    _result =
        ref.read(receivedSearchesProvider).read(widget.requestId, page: _page);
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
    if (oldWidget.requestId != widget.requestId) {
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
    ref.watch(receivedSearchesProvider);
    return FutureBuilder<SharedRequest>(
      future: _result,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final data = loading ? null : snapshot.data;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            toolbarHeight:
                MediaQuery.textScalerOf(context).scale(18) > 24 ? 104 : 64,
            leading: Navigator.canPop(context)
                ? IconButton(
                    tooltip: 'Volver',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: const AppLineIcon(AppIcons.back),
                    onPressed: () => Navigator.maybePop(context))
                : null,
            title: Text('Solicitud compartida',
                maxLines: 2,
                textAlign: TextAlign.center,
                style: AppTypography.h2),
            actions: [
              if (data != null)
                IconButton(
                  tooltip: 'Actualizar solicitud',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => _go(_page),
                  icon: const AppLineIcon(AppIcons.retry,
                      size: AppIconSize.action),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            top: false,
            child: loading
                ? Center(
                    child: MediaQuery.disableAnimationsOf(context)
                        ? Text('Cargando solicitud…', style: AppTypography.body)
                        : const CircularProgressIndicator(
                            semanticsLabel: 'Cargando solicitud'))
                : data == null
                    ? SharedRequestFailure(
                        problem: snapshot.error, retry: () => _go(_page))
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: _RequestDetail(data: data, onPage: _go),
                        ),
                      ),
          ),
        );
      },
    );
  }
}

class _RequestDetail extends StatelessWidget {
  const _RequestDetail({required this.data, required this.onPage});

  final SharedRequest data;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final notes = data.description?.trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        SharedRequestSummary(request: data),
        if (notes != null && notes.isNotEmpty) ...[
          const SizedBox(height: 24),
          Semantics(
              header: true,
              child: Text('Descripción', style: AppTypography.h2)),
          const SizedBox(height: 8),
          Text(notes, style: AppTypography.body),
        ],
        if (data.photos.isNotEmpty) ...[
          const SizedBox(height: 24),
          Semantics(
              header: true,
              child: Text('Fotos del repuesto', style: AppTypography.h2)),
          const SizedBox(height: 8),
          RequestPhotoGallery(urls: data.photos, showTitle: false),
        ],
        const SizedBox(height: 28),
        Semantics(
          header: true,
          label:
              data.total == 1 ? '1 cotización' : '${data.total} cotizaciones',
          excludeSemantics: true,
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Cotizaciones', style: AppTypography.h1),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.celesteMuted,
                    borderRadius: BorderRadius.circular(20)),
                child: Text('${data.total}',
                    style: AppTypography.label
                        .copyWith(color: AppColors.celesteInk)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (data.total == 0)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const AppLineIcon(AppIcons.inbox, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('Todavía no hay cotizaciones.',
                      style: AppTypography.body)),
            ]),
          ),
        for (final quote in data.quotes)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SharedQuoteCard(quote: quote)),
        if (data.page > 1 || data.hasNext)
          TextButtonTheme(
              data: TextButtonThemeData(
                  style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.celesteInk,
                textStyle: AppTypography.label,
              )),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed:
                        data.page > 1 ? () => onPage(data.page - 1) : null,
                    child: const Text('Anterior'),
                  ),
                  Text('Página ${data.page}',
                      style: AppTypography.meta
                          .copyWith(color: AppColors.grey700)),
                  TextButton(
                    onPressed:
                        data.hasNext ? () => onPage(data.page + 1) : null,
                    child: const Text('Siguiente'),
                  ),
                ],
              )),
      ],
    );
  }
}
