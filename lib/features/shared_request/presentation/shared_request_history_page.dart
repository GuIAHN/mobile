import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/skeleton_loader.dart';
import '../../../core/di/received_searches_dependencies.dart';
import '../domain/shared_request.dart';
import 'shared_request_failure.dart';
import 'shared_request_page.dart';

final historyPageProvider = FutureProvider.autoDispose
    .family<ReceivedPage, int>(
        (ref, page) => ref.watch(receivedSearchesProvider).list(page),
        dependencies: [receivedSearchesProvider]);

class SharedRequestHistoryPage extends ConsumerStatefulWidget {
  const SharedRequestHistoryPage({super.key});

  @override
  ConsumerState<SharedRequestHistoryPage> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<SharedRequestHistoryPage>
    with WidgetsBindingObserver {
  int page = 1;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void refresh() => ref.invalidate(historyPageProvider(page));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> open(ReceivedSummary row) async {
    await context.push(RouteNames.receivedDetail(row.id));
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(historyPageProvider(page));
    return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
            backgroundColor: AppColors.background,
            centerTitle: true,
            leading: IconButton(
                tooltip: 'Volver',
                icon: const AppLineIcon(AppIcons.back),
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(RouteNames.home)),
            title: Text('Compartidas', style: AppTypography.h1)),
        body: SafeArea(
            child: result.when(
          skipLoadingOnRefresh: true,
          loading: () => ListView(
              padding: const EdgeInsets.all(24),
              children: List.generate(
                  3,
                  (_) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: MediaQuery.disableAnimationsOf(context)
                          ? const SizedBox(
                              height: 92,
                              child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(20)))))
                          : const SkeletonBox(height: 92, borderRadius: 20)))),
          error: (error, _) =>
              SharedRequestFailure(problem: error, retry: refresh),
          data: (data) => RefreshIndicator(
              onRefresh: () => ref.refresh(historyPageProvider(page).future),
              child: ListView(
                  key: PageStorageKey('shared-history-$page'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  children: [
                    if (data.items.isEmpty)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 64),
                          child: Column(children: [
                            const AppLineIcon(AppIcons.link),
                            const SizedBox(height: 16),
                            Text(
                                'Aquí aparecerán las solicitudes que abras desde un enlace.',
                                textAlign: TextAlign.center,
                                style: AppTypography.body)
                          ])),
                    for (final row in data.items)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _HistoryRow(row: row, onTap: () => open(row))),
                    if (page > 1 || data.hasNext)
                      Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                                onPressed: page > 1
                                    ? () => setState(() => page--)
                                    : null,
                                child: const Text('Anterior')),
                            Text('Página $page', style: AppTypography.meta),
                            TextButton(
                                onPressed: data.hasNext
                                    ? () => setState(() => page++)
                                    : null,
                                child: const Text('Siguiente'))
                          ]),
                  ])),
        )));
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.row, required this.onTap});
  final ReceivedSummary row;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final status = sharedStatusLabel(row.status);
    return Semantics(
        button: true,
        label: '${row.title}, ${row.vehicle}, $status',
        onTap: onTap,
        child: ExcludeSemantics(
            child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onTap,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          const AppLineIcon(AppIcons.requests),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(row.title, style: AppTypography.title),
                                const SizedBox(height: 3),
                                Text(row.vehicle, style: AppTypography.body),
                                const SizedBox(height: 6),
                                Text(status,
                                    style: AppTypography.meta.copyWith(
                                        color: row.status == 'OPEN'
                                            ? AppColors.successInk
                                            : AppColors.textMeta)),
                              ])),
                          const SizedBox(width: 8),
                          const AppLineIcon(AppIcons.next, size: 18),
                        ]))))));
  }
}

/// Resolve the link only on entry. Paging, retries of detail reads and
/// foreground refreshes use the account-scoped ID.
class ReceivedRequestOpeningPage extends ConsumerStatefulWidget {
  const ReceivedRequestOpeningPage.link(String this.token, {super.key})
      : requestId = null;
  const ReceivedRequestOpeningPage.saved(String this.requestId, {super.key})
      : token = null;
  final String? token, requestId;
  @override
  ConsumerState<ReceivedRequestOpeningPage> createState() => _OpeningState();
}

class _OpeningState extends ConsumerState<ReceivedRequestOpeningPage> {
  late Future<OpenedSearch> opening;
  @override
  void initState() {
    super.initState();
    opening = load();
  }

  Future<OpenedSearch> load() async {
    final api = ref.read(receivedSearchesProvider);
    final token = widget.token;
    final opened = token == null
        ? await api.reopen(widget.requestId!)
        : await api.openLink(token);
    if (mounted && token != null && ModalRoute.of(context)?.isCurrent == true) {
      ref.invalidate(historyPageProvider);
      context.go(RouteNames.receivedDetail(opened.requestId),
          extra: opened.requestId);
      if (opened.firstOpen) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Guardada en Solicitudes → Compartidas')));
      }
    }
    return opened;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(receivedSearchesProvider);
    return FutureBuilder<OpenedSearch>(
        future: opening,
        builder: (context, snapshot) {
          if (snapshot.hasData && widget.requestId != null) {
            return SharedRequestPage(requestId: widget.requestId!);
          }
          return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                  backgroundColor: AppColors.background,
                  centerTitle: true,
                  title: Text('Solicitud compartida', style: AppTypography.h2),
                  leading: IconButton(
                      tooltip: 'Volver',
                      icon: const AppLineIcon(AppIcons.back),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(RouteNames.home))),
              body: SafeArea(
                  child: snapshot.hasError
                      ? SharedRequestFailure(
                          problem: snapshot.error,
                          retry: () => setState(() => opening = load()))
                      : const Center(
                          child: CircularProgressIndicator(
                              semanticsLabel: 'Abriendo solicitud'))));
        });
  }
}
