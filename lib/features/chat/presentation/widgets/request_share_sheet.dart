import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/domain/entities/user.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/providers/current_user_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/utils/subcategory_presentation.dart';
import '../../domain/entities/chat_thread.dart';
import '../providers/chat_providers.dart';

Future<void> showRequestShareSheet(
  BuildContext context, {
  required ChatThread thread,
  required User owner,
  required VoidCallback onLinkChanged,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 300),
              reverseDuration: Duration(milliseconds: 220)),
      builder: (_) => _RequestShareSheet(
          thread: thread, owner: owner, onLinkChanged: onLinkChanged),
    );

class _RequestShareSheet extends ConsumerStatefulWidget {
  const _RequestShareSheet(
      {required this.thread, required this.owner, required this.onLinkChanged});
  final ChatThread thread;
  final User owner;
  final VoidCallback onLinkChanged;

  @override
  ConsumerState<_RequestShareSheet> createState() => _RequestShareSheetState();
}

enum _Action { create, share, copy, revoke }

enum _Panel {
  inactive('Acceso por enlace', 'Crear enlace', AppIcons.link, _Action.create),
  active('Enlace activo', 'Compartir enlace', AppIcons.share, _Action.share),
  confirmRevoke('¿Desactivar este enlace?', 'Desactivar enlace',
      AppIcons.cancellation, _Action.revoke);

  const _Panel(this.heading, this.label, this.icon, this.action);
  final String heading;
  final String label;
  final IconData icon;
  final _Action action;
}

class _RequestShareSheetState extends ConsumerState<_RequestShareSheet> {
  late _Panel _panel = widget.thread.isShared ? _Panel.active : _Panel.inactive;
  bool _copied = false;
  _Action? _busy;
  String? _error;
  Uri? _link;
  final _shareButtonKey = GlobalKey();

  bool _sameOwner(User? user) =>
      user != null &&
      user.canShareSearchRequests &&
      user.id == widget.owner.id &&
      user.role == widget.owner.role;

  bool get _canDeliver =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      _sameOwner(ref.read(currentUserProvider));

  void _showFailure(Failure failure) {
    if (!_canDeliver) return;
    setState(() => _error =
        failure is NotFoundFailure || failure is ForbiddenFailure
            ? 'Esta solicitud ya no está disponible para compartir.'
            : failure.message);
  }

  Future<void> _run(_Action action) async {
    if (_busy != null || !_canDeliver) return;
    setState(() {
      _busy = action;
      _error = null;
      _copied = false;
    });
    final sharing = ref.read(manageRequestSharingUseCaseProvider);
    // Refresh the owning page even if the user closes the sheet during HTTP.
    final changed = widget.onLinkChanged;
    try {
      if (action == _Action.revoke) {
        final result = await sharing.revoke(widget.thread.id);
        result.fold(_showFailure, (_) {
          changed();
          if (_canDeliver) {
            setState(() {
              _link = null;
              _panel = _Panel.inactive;
            });
          }
        });
        return;
      }
      if (_link == null) {
        final result = await sharing.enable(widget.thread.id);
        result.fold(_showFailure, (link) {
          changed();
          if (_canDeliver) {
            setState(() {
              _link = link;
              _panel = _Panel.active;
            });
          }
        });
      }
      final link = _link;
      if (link == null || !_canDeliver) return;
      if (action == _Action.copy) {
        await Clipboard.setData(ClipboardData(text: link.toString()));
        if (_canDeliver) setState(() => _copied = true);
      } else if (action == _Action.share) {
        final box =
            _shareButtonKey.currentContext!.findRenderObject() as RenderBox;
        await SharePlus.instance.share(ShareParams(
          text: link.toString(),
          title: 'Compartir solicitud',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          mailToFallbackEnabled: false,
        ));
      }
    } catch (_) {
      if (_canDeliver) {
        setState(() => _error = switch (action) {
              _Action.share =>
                'No se pudo abrir el menú para compartir. Puedes copiar el enlace.',
              _Action.copy =>
                'No se pudo copiar el enlace. Inténtalo de nuevo.',
              _ => 'No se pudo actualizar el enlace. Inténtalo de nuevo.',
            });
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _setPanel(_Panel panel) => setState(() {
        _panel = panel;
        _error = null;
        _copied = false;
      });

  @override
  Widget build(BuildContext context) {
    final allowed = _sameOwner(ref.watch(currentUserProvider));
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    ref.listen(
        requestDetailProvider(
            (requestId: widget.thread.id, role: widget.owner.role)), (_, next) {
      if (next case AsyncData(isLoading: false, value: final updated?)) {
        if (updated.isShared != (_panel != _Panel.inactive)) {
          _link = null;
          _setPanel(updated.isShared ? _Panel.active : _Panel.inactive);
        }
      }
    });
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.grey300,
                      borderRadius: BorderRadius.circular(4),
                    ))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: Semantics(
                      header: true,
                      child: Text('Compartir solicitud',
                          style: AppTypography.h1))),
              IconButton(
                tooltip: 'Cerrar',
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                icon:
                    const AppLineIcon(AppIcons.close, size: AppIconSize.action),
              ),
            ]),
            const SizedBox(height: 12),
            if (allowed) ...[
              _RequestPreview(thread: widget.thread),
              const SizedBox(height: 20),
              if (reduceMotion)
                _buildActions()
              else
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _buildActions(),
                ),
            ] else
              Text('Tu perfil ya no tiene acceso a esta solicitud.',
                  style: AppTypography.body),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    final confirming = _panel == _Panel.confirmRevoke;
    final enabled = _busy == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          AppLineIcon(confirming ? AppIcons.warning : AppIcons.link,
              size: AppIconSize.inline,
              color: switch (_panel) {
                _Panel.inactive => AppColors.textSecondary,
                _Panel.active => AppColors.successInk,
                _Panel.confirmRevoke => AppColors.errorInk,
              }),
          const SizedBox(width: 8),
          Expanded(
              child: Semantics(
                  liveRegion: true,
                  child: Text(_panel.heading, style: AppTypography.title))),
        ]),
        const SizedBox(height: 6),
        Text(
            confirming
                ? 'Las personas que lo recibieron perderán el acceso. Podrás crear un enlace nuevo.'
                : 'Cualquier persona con el enlace podrá ver los detalles, las fotos y las cotizaciones actualizadas.',
            style: AppTypography.body.copyWith(color: AppColors.grey700)),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Semantics(
              liveRegion: true,
              child: Text(_error!,
                  style: AppTypography.bodySm
                      .copyWith(color: AppColors.errorInk))),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          key: _shareButtonKey,
          onPressed: enabled ? () => _run(_panel.action) : null,
          style: FilledButton.styleFrom(
            backgroundColor:
                confirming ? AppColors.errorInk : AppColors.primary,
            foregroundColor: AppColors.textOnPrimary,
            minimumSize: const Size.fromHeight(54),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: const StadiumBorder(),
            textStyle: AppTypography.h1,
          ),
          icon: _busy == _panel.action
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textSecondary,
                      semanticsLabel: 'Cargando'))
              : AppLineIcon(_panel.icon, size: AppIconSize.action),
          label: Text(_panel.label, textAlign: TextAlign.center),
        ),
        if (_panel != _Panel.inactive) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: !enabled
                ? null
                : confirming
                    ? () => _setPanel(_Panel.active)
                    : () => _run(_Action.copy),
            icon: AppLineIcon(
                confirming
                    ? AppIcons.back
                    : _copied
                        ? AppIcons.selected
                        : AppIcons.copy,
                size: AppIconSize.inline),
            label: Semantics(
                liveRegion: true,
                child: Text(confirming
                    ? 'Conservar enlace'
                    : _copied
                        ? 'Enlace copiado'
                        : 'Copiar enlace')),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size.fromHeight(48),
                textStyle: AppTypography.title),
          ),
        ],
        if (_panel == _Panel.active)
          TextButton(
            onPressed: enabled ? () => _setPanel(_Panel.confirmRevoke) : null,
            style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size.fromHeight(48),
                textStyle: AppTypography.label),
            child: const Text('Desactivar enlace'),
          ),
      ],
    );
  }
}

class _RequestPreview extends StatelessWidget {
  const _RequestPreview({required this.thread});
  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    final part = presentSubcategoryName(
      name: thread.subcategory,
      isCatchAll: thread.subcategoryIsCatchAll,
      audience: SubcategoryPresentationAudience.requester,
    );
    final vehicle = [
      thread.title,
      if (thread.vehicleYear != null) thread.vehicleYear.toString()
    ].join(' ').trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.background, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        const AppLineIcon(AppIcons.vehicle),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(part, style: AppTypography.title),
          if (vehicle.isNotEmpty && vehicle != part) ...[
            const SizedBox(height: 3),
            Text(vehicle,
                style: AppTypography.bodySm.copyWith(color: AppColors.grey700)),
          ],
        ])),
      ]),
    );
  }
}
