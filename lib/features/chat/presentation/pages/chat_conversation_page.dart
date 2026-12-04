import '../../../../shared/refresh/app_data_refresh.dart';
import '../../../../shared/store_sellers/presentation/store_sellers_scope.dart';
import '../widgets/offer_updated_notice.dart';
import '../../../../core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/error/failures.dart';
import '../providers/chat_providers.dart';
import '../../../../shared/utils/buyer_identity.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/chat_message_composer.dart';
import '../widgets/active_offer_header_card.dart';
import '../widgets/sale_consensus_banner.dart';
import '../widgets/confirm_purchase_dialog.dart';
import '../widgets/purchase_price_changed_dialog.dart';
import '../widgets/cancel_purchase_dialog.dart';
import '../widgets/non_delivery_dialog.dart';
import '../../domain/entities/chat_conversation.dart';
import '../widgets/moderation_blocked_dialog.dart';
import '../widgets/store_contact_sheet.dart';
import '../widgets/quote_input_dialog.dart';
import '../widgets/decline_match_dialog.dart';
import '../../../../core/providers/current_user_provider.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../../../shared/utils/subcategory_presentation.dart';

class ChatConversationPage extends ConsumerStatefulWidget {
  final String conversationId;
  final bool reviewOfferUpdate;
  final List<String> updatedFields;

  const ChatConversationPage({
    super.key,
    required this.conversationId,
    this.reviewOfferUpdate = false,
    this.updatedFields = const [],
  });

  @override
  ConsumerState<ChatConversationPage> createState() =>
      _ChatConversationPageState();
}

class _ChatConversationPageState extends ConsumerState<ChatConversationPage> {
  final _messageController = TextEditingController();
  final _messageFocusNode = FocusNode();
  final _scrollController = ScrollController();
  bool _canSend = false;
  bool _isSending = false;
  bool _isQuoting = false;
  bool _quoteEditorOpen = false;
  bool _checkedRequestChangeOnEntry = false;
  RequestUnavailableFailure? _unavailableFailure;
  bool _isDeclining = false;
  bool _declinedLocally = false;
  bool _isConsensusBusy = false;
  bool _isBuying = false;
  bool _mustRefreshOffer = false;
  ChatConversation? _purchaseSnapshot;

  void _notifyRequestChangeOnEntry(ChatConversation details,
      {required bool isStore}) {
    if (_checkedRequestChangeOnEntry) return;
    _checkedRequestChangeOnEntry = true;
    if (!details.hasFormalQuote || !details.requestChangedSinceQuote) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
      if (isStore) {
        showDialog<void>(
          context: context,
          animationStyle: MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
          builder: (context) => AlertDialog(
            key: const Key('request-changed-entry-notice'),
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            scrollable: true,
            title: Text('Solicitud modificada', style: AppTypography.h1),
            content: Text(
                'El cliente modificó la solicitud del repuesto. Revisa los cambios para decidir si debes actualizar tu cotización.',
                style: AppTypography.body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTypography.label,
                    minimumSize: const Size(48, 48)),
                child: const Text('Entendido'),
              )
            ],
          ),
        );
      } else {
        context.showSnackBar(
          'Actualizaste la solicitud después de esta cotización. Revisa los detalles antes de comprar.',
          clearQueue: false,
          duration: const Duration(seconds: 6),
        );
      }
    });
  }

  Future<void> _reviewChangedPrice() => showDialog<void>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => PurchasePriceChangedDialog(reloadOffer: () async {
            final fresh = await ref.refresh(
                chatConversationDetailsProvider(widget.conversationId).future);
            if (fresh.purchaseTotal == null) {
              throw StateError('Total de compra no disponible');
            }
            if (mounted) {
              setState(() {
                _mustRefreshOffer = false;
                _purchaseSnapshot = null;
              });
            }
            return fresh;
          }));

  Future<void> _buyOffer(ChatConversation details) async {
    if (_isBuying) return;
    final current =
        ref.read(chatConversationDetailsProvider(widget.conversationId));
    if ((widget.reviewOfferUpdate && current.isLoading) ||
        (current.hasError && !_mustRefreshOffer)) {
      return;
    }
    // Capture the amount before awaiting the dialog: realtime updates must
    // never replace the total the buyer actually reviewed.
    final expectedTotal = details.purchaseTotal;
    if (details.offerId == null) return;
    setState(() => _isBuying = true);
    try {
      if (_mustRefreshOffer) {
        await _reviewChangedPrice();
        return;
      }
      if (expectedTotal == null) return;
      final confirmed =
          await ConfirmPurchaseDialog.show(context, details: details);
      if (confirmed != true || !mounted) return;
      final result = await ref
          .read(requestPurchaseControllerProvider.notifier)
          .buy(
              requestId: details.threadId,
              offerId: details.offerId!,
              expectedTotal: expectedTotal);
      if (!mounted) return;
      await result.fold<Future<void>>((failure) async {
        if (failure is OfferPriceChangedFailure) {
          setState(() {
            _mustRefreshOffer = true;
            _purchaseSnapshot = details;
          });
          await _reviewChangedPrice();
        } else {
          context.showSnackBar(failure.message, isError: true);
        }
      }, (_) async {
        var fresh = details;
        try {
          fresh = await ref.refresh(
            chatConversationDetailsProvider(widget.conversationId).future,
          );
        } catch (_) {
          // The purchase succeeded even if its updated contact details did not load.
        }
        if (!mounted) return;
        await StoreContactSheet.show(context,
            details: fresh, isPostPurchase: true);
      });
    } finally {
      if (mounted) setState(() => _isBuying = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadOlderNearTop);
    _messageController.addListener(_handleTextChange);
    _messageFocusNode.addListener(_handleFocusChange);
    if (widget.reviewOfferUpdate) {
      Future.microtask(() {
        if (mounted) {
          ref.invalidate(
              chatConversationDetailsProvider(widget.conversationId));
        }
      });
    }
    // Mark as read in the background
    Future.microtask(() async {
      await ref.read(markAsReadUseCaseProvider).call(widget.conversationId);
      if (mounted) {
        ref.invalidate(myConversationsProvider);
      }
    });
  }

  void _handleTextChange() {
    final canSend = _messageController.text.trim().isNotEmpty;
    if (canSend != _canSend) {
      setState(() => _canSend = canSend);
    }
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _messageController.removeListener(_handleTextChange);
    _messageFocusNode.removeListener(_handleFocusChange);
    _messageController.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadOlderNearTop() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final remaining = _unavailableFailure != null
        ? position.extentBefore
        : position.extentAfter;
    final history = ref.read(messageHistoryProvider(widget.conversationId));
    if (remaining < 600 &&
        history.hasMore &&
        !history.isLoading &&
        history.error == null) {
      ref
          .read(chatMessagesProvider(widget.conversationId).notifier)
          .loadOlder();
    }
  }

  Widget _historyFooter(MessageHistoryState history) {
    if (!history.hasMore && history.error == null) {
      return const SizedBox.shrink();
    }
    return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: history.isLoading
              ? Center(
                  child: Semantics(
                      label: 'Cargando mensajes anteriores',
                      child: const CircularProgressIndicator()))
              : Center(
                  child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(180, 48),
                      foregroundColor: AppColors.textPrimary),
                  onPressed: () {
                    final notifier = ref.read(
                        chatMessagesProvider(widget.conversationId).notifier);
                    if (history.retryRefresh) {
                      notifier.loadMessages();
                    } else {
                      notifier.loadOlder();
                    }
                  },
                  child: Text(history.error != null
                      ? 'Reintentar mensajes anteriores'
                      : 'Mensajes anteriores'),
                )),
        ));
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo((_unavailableFailure != null
            ? _scrollController.position.maxScrollExtent
            : _scrollController.position.minScrollExtent));
        return;
      }
      _scrollController.animateTo(
        (_unavailableFailure != null
            ? _scrollController.position.maxScrollExtent
            : _scrollController.position.minScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    final notifier =
        ref.read(chatMessagesProvider(widget.conversationId).notifier);

    try {
      await notifier.sendMessage(text);
      _messageController.clear();
      if (mounted) setState(() => _isSending = false);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        final message = e is RealtimeRequestException
            ? e.message
            : e.toString().replaceAll('Exception:', '').trim();
        // Moderation rejections get a dedicated dialog (deliberate policy
        // violation) instead of the generic notification used for transient
        // errors (disconnects, not-a-participant, etc.).
        if (e is RealtimeRequestException && e.code == 'CONTENT_REJECTED') {
          ModerationBlockedDialog.show(context);
        } else {
          context.showSnackBar(message, isError: true);
        }
      }
    }
  }

  Future<void> _quoteFromChat(String offerId, String requestTitle,
      String requestId, int quantity) async {
    if (_isQuoting || _quoteEditorOpen || _unavailableFailure != null) return;
    final initial = ref
        .read(chatConversationDetailsProvider(widget.conversationId))
        .valueOrNull;
    setState(() => _quoteEditorOpen = true);
    try {
      await QuoteInputDialog.show(context, requestTitle,
          quantity: quantity, initialOffer: initial, onSubmit: (patch) async {
        setState(() => _isQuoting = true);
        try {
          final result = await ref.read(quoteOfferUseCaseProvider)(
              offerId: offerId,
              unitPrice: patch['unitPrice'] as double?,
              updateDeliveryCost: patch['updateDeliveryCost'] == true,
              deliveryCost: patch['deliveryCost'] as double?,
              brand: patch['brand'] as String?,
              sparePhotoUrls: patch['sparePhotoUrls'] as List<String>?,
              message: patch['message'] as String?);
          if (!mounted) return const UnexpectedFailure();
          return result.fold((failure) {
            if (failure is RequestUnavailableFailure || failure.code == 409) {
              if (failure is RequestUnavailableFailure) {
                setState(() => _unavailableFailure = failure);
              }
              _refreshQuotedOffer(requestId);
            }
            return failure;
          }, (_) {
            _refreshQuotedOffer(requestId);
            return null;
          });
        } finally {
          if (mounted) setState(() => _isQuoting = false);
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isQuoting = false;
          _quoteEditorOpen = false;
        });
      }
    }
  }

  void _refreshQuotedOffer(String requestId) {
    ref.invalidate(chatConversationDetailsProvider(widget.conversationId));
    ref.invalidate(myConversationsProvider);
    ref.invalidate(storeSalesRequestsProvider);
    ref.invalidate(storeRequestsByStatusProvider);
    ref.invalidate(
        requestDetailProvider((requestId: requestId, role: UserRole.store)));
    ref.invalidate(chatConversationsProvider(requestId));
  }

  Future<void> _cancelPurchase(String offerId, {required bool isStore}) async {
    if (_isConsensusBusy) return;
    const success = 'Solicitud de cancelación enviada.';
    if (isStore) {
      final selection = await NonDeliveryDialog.show(context);
      if (selection == null || !mounted) return;
      return _runConsensus(
        () => ref.read(cancelSaleByStoreUseCaseProvider)(
          offerId,
          reasonCode: selection.reasonCode,
          note: selection.note,
        ),
        successMessage: success,
      );
    }

    final selection = await CancelPurchaseDialog.show(context);
    if (selection == null || !mounted) return;
    return _runConsensus(
      () => ref.read(cancelOfferUseCaseProvider)(offerId,
          reason: selection.reason),
      successMessage: success,
    );
  }

  Future<void> _objectDelivery(String offerId) async {
    if (_isConsensusBusy) return;
    final selection =
        await CancelPurchaseDialog.show(context, deliveryObjection: true);
    if (selection == null || !mounted) return;
    return _runConsensus(
      () => ref.read(objectDeliveryUseCaseProvider)(offerId,
          note: selection.reason),
      successMessage: 'Soporte recibió tu reporte.',
    );
  }

  Future<void> _runConsensus(
    Future<Either<Failure, void>> Function() action, {
    String? successMessage,
  }) async {
    if (_isConsensusBusy) return;
    setState(() => _isConsensusBusy = true);
    try {
      final result = await action();
      if (!mounted) return;
      final refresh = result.fold((failure) {
        context.showSnackBar(failure.message, isError: true);
        return failure.code == 409;
      }, (_) {
        if (successMessage != null) context.showSnackBar(successMessage);
        return true;
      });
      if (!refresh) return;
      ref.invalidate(chatConversationDetailsProvider(widget.conversationId));
      ref.invalidate(myConversationsProvider);
      ref.invalidate(consumerRequestsProvider);
      ref.invalidate(storeSalesRequestsProvider);
      ref.invalidate(storeRequestsByStatusProvider);
      ref.invalidate(requestDetailProvider);
      ref.invalidate(chatConversationsProvider);
      ref.read(appDataRefreshProvider.notifier).refresh(
        {AppDataArea.purchases, AppDataArea.salesMetrics},
      );
    } finally {
      if (mounted) setState(() => _isConsensusBusy = false);
    }
  }

  Widget _buildSaleConsensus(ChatConversation details,
      {required bool isStore, required bool refreshing}) {
    final offerId = details.offerId!;
    return SaleConsensusBanner(
      details: details,
      isStore: isStore,
      busy: _isConsensusBusy || refreshing,
      submitting: _isConsensusBusy,
      onRequestCancellation: () => _cancelPurchase(offerId, isStore: isStore),
      onMarkDelivered: () => _runConsensus(
        () => ref.read(deliverOfferUseCaseProvider)(offerId),
        successMessage:
            'Marcaste la entrega. El comprador tiene 48 horas para responder.',
      ),
      onConfirmReceipt: () => _runConsensus(
        () => ref.read(confirmDeliveryUseCaseProvider)(offerId),
        successMessage: 'Recepción confirmada.',
      ),
      onObjectDelivery: () => _objectDelivery(offerId),
      onRespond: (action) => _runConsensus(
        () => ref.read(respondCancellationRequestUseCaseProvider)(offerId,
            action: action),
      ),
      onWithdraw: () => _runConsensus(
        () => ref.read(withdrawCancellationRequestUseCaseProvider)(offerId),
        successMessage: 'Retiraste la solicitud de cancelación.',
      ),
    );
  }

  Future<void> _declineFromChat(ChatConversation details) async {
    final searchMatchId = details.searchMatchId;
    if (searchMatchId == null || _isDeclining) return;

    final reason = await DeclineMatchDialog.show(context);
    if (reason == null || !mounted) return;

    setState(() => _isDeclining = true);
    try {
      final result = await ref.read(declineMatchUseCaseProvider)(
        searchMatchId,
        reason,
      );
      var succeeded = false;
      result.fold(
        (failure) {
          if (mounted) {
            context.showSnackBar(
              'No se pudo marcar como no atendida: ${failure.message}',
              isError: true,
            );
          }
        },
        (_) => succeeded = true,
      );
      if (!succeeded || !mounted) return;

      setState(() => _declinedLocally = true);
      ref.invalidate(chatConversationDetailsProvider(widget.conversationId));
      ref.invalidate(myConversationsProvider);
      ref.invalidate(storeSalesRequestsProvider);
      ref.invalidate(storeRequestsByStatusProvider);
      ref
          .read(appDataRefreshProvider.notifier)
          .refresh({AppDataArea.salesMetrics});
      await ref
          .read(chatMessagesProvider(widget.conversationId).notifier)
          .loadMessages();
      if (mounted) {
        context.showSnackBar('Marcaste esta solicitud como no atendida.');
      }
    } finally {
      if (mounted) setState(() => _isDeclining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync =
        ref.watch(chatMessagesProvider(widget.conversationId));
    final history = ref.watch(messageHistoryProvider(widget.conversationId));
    final currentRole = ref.watch(currentRoleProvider);
    final isStore = currentRole == UserRole.store;

    // Scroll to bottom when data initially loads or updates
    ref.listen(chatMessagesProvider(widget.conversationId), (prev, next) {
      final oldMessages = prev?.valueOrNull;
      final newMessages = next.valueOrNull;
      if (newMessages != null &&
          newMessages.isNotEmpty &&
          (oldMessages == null ||
              oldMessages.isEmpty ||
              oldMessages.first.id != newMessages.first.id)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToBottom();
        });
      }
    });

    final detailsAsync =
        ref.watch(chatConversationDetailsProvider(widget.conversationId));
    final details = detailsAsync.valueOrNull;
    final RequestDetailKey? requestKey = isStore &&
            details?.hasQuote == true &&
            details!.threadId != 'DIRECT' &&
            details.threadId != details.offerId
        ? (requestId: details.threadId, role: currentRole)
        : null;
    final requestAsync = requestKey == null
        ? null
        : ref.watch(requestDetailProvider(requestKey));
    final request = requestAsync?.valueOrNull;
    final sellerHeader = isStore &&
            details?.hasFormalQuote == false &&
            details?.offerStatus == 'INQUIRY' &&
            !detailsAsync.isLoading &&
            !detailsAsync.hasError &&
            request?.offerId != null &&
            request!.canChangeSeller
        ? StoreSellersScope.maybeOf(context)
            ?.headerSeller
            ?.call(request.offerId!, request.seller, true)
        : null;

    if (!detailsAsync.isLoading && !detailsAsync.hasError && details != null) {
      _notifyRequestChangeOnEntry(details, isStore: isStore);
    }
    final canEditOffer = _unavailableFailure == null &&
        isStore &&
        !detailsAsync.isLoading &&
        !detailsAsync.hasError &&
        request != null &&
        request.isEditableAt(DateTime.now()) &&
        details?.offerId != null &&
        details?.hasFormalQuote == true &&
        const ['INQUIRY', 'SENT', 'ACCEPTED'].contains(details?.offerStatus) &&
        (request.canEditQuote ??
            const ['INQUIRY', 'SENT'].contains(details?.offerStatus));
    final requestPhotos = request?.photoUrls.isNotEmpty == true
        ? request!.photoUrls
        : [if (request?.coverPhotoUrl != null) request!.coverPhotoUrl!];
    final participantName = isStore
        ? BuyerIdentity.displayName(
            details?.participantName, details?.offerStatus)
        : details?.participantName;
    final hideBuyerIdentity =
        isStore && !BuyerIdentity.isRevealed(details?.offerStatus);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        toolbarHeight: kToolbarHeight +
            (MediaQuery.textScalerOf(context).scale(14) - 14)
                    .clamp(0, double.infinity) *
                3,
        actions: [
          if (sellerHeader != null)
            ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .46),
                child: sellerHeader),
          if (canEditOffer)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .32),
                child: TextButton(
                  key: const Key('edit-offer-button'),
                  onPressed: _isQuoting ||
                          _quoteEditorOpen ||
                          _isConsensusBusy ||
                          _isDeclining
                      ? null
                      : () => _quoteFromChat(
                          details!.offerId!,
                          details.subcategoryName ?? 'Repuesto',
                          details.threadId,
                          details.quantity),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTypography.label,
                    minimumSize: const Size(48, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  child:
                      const Text('Editar oferta', textAlign: TextAlign.center),
                ),
              ),
            ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: detailsAsync.when(
          loading: () => const Text('Cargando...'),
          error: (_, __) => const Text('Chat'),
          data: (details) {
            final hideStoreIdentity = !isStore && !details.revealsStoreIdentity;
            final avatarUrl = hideStoreIdentity || hideBuyerIdentity
                ? null
                : details.participantAvatarUrl;
            return Row(
              children: [
                Semantics(
                  image: true,
                  label: hideStoreIdentity
                      ? 'Perfil genérico de la tienda'
                      : hideBuyerIdentity
                          ? 'Perfil de $participantName'
                          : 'Foto de perfil de $participantName',
                  child: Container(
                    key: hideStoreIdentity
                        ? const Key('generic-store-avatar')
                        : hideBuyerIdentity
                            ? const Key('generic-buyer-avatar')
                            : const Key('participant-avatar'),
                    width: 40,
                    height: 40,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      color: AppColors.grey200,
                      shape: BoxShape.circle,
                    ),
                    child: avatarUrl != null && avatarUrl.isNotEmpty
                        ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const AppLineIcon(
                              AppIcons.account,
                              size: AppIconSize.action,
                              color: AppColors.textSecondary,
                            ),
                          )
                        : AppLineIcon(
                            hideStoreIdentity
                                ? AppIcons.store
                                : AppIcons.account,
                            size: AppIconSize.action,
                            color: AppColors.textSecondary,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        participantName ?? 'Usuario',
                        style: GoogleFonts.hankenGrotesk(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        isStore ? 'Solicitud' : 'Tienda',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.hankenGrotesk(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
                child: LayoutBuilder(
                    builder: (context, constraints) => Column(
                          children: [
                            if ((widget.reviewOfferUpdate ||
                                    (detailsAsync.hasError &&
                                        !_mustRefreshOffer)) &&
                                detailsAsync.valueOrNull == null)
                              Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24),
                                  child: OfferUpdatedNotice(
                                      actualUpdate: widget.reviewOfferUpdate,
                                      fields: widget.updatedFields,
                                      loading: detailsAsync.isLoading,
                                      failed: detailsAsync.hasError,
                                      onRetry: () => ref.invalidate(
                                          chatConversationDetailsProvider(
                                              widget.conversationId)))),
                            // ── Acciones de consulta (tienda, oferta en INQUIRY) ─────────────
                            // En una sola fila para conservar el espacio vertical del chat.
                            // Se mantiene lejos del compositor para evitar toques accidentales.
                            if (isStore &&
                                detailsAsync.valueOrNull?.isInquiry == true &&
                                detailsAsync.valueOrNull?.offerId != null &&
                                detailsAsync.valueOrNull?.declinedAt == null &&
                                !_declinedLocally &&
                                _unavailableFailure == null)
                              Container(
                                key: const Key('inquiry-actions-bar'),
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 6),
                                color: Colors.white,
                                child: Row(
                                  children: [
                                    if (detailsAsync
                                            .valueOrNull!.searchMatchId !=
                                        null)
                                      Expanded(
                                        child: SizedBox(
                                          height: 48,
                                          child: OutlinedButton.icon(
                                            key: const Key(
                                                'decline-inquiry-button'),
                                            onPressed: _isQuoting ||
                                                    _quoteEditorOpen ||
                                                    _isDeclining
                                                ? null
                                                : () => _declineFromChat(
                                                      detailsAsync.valueOrNull!,
                                                    ),
                                            icon: _isDeclining
                                                ? const SizedBox.square(
                                                    dimension: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                  )
                                                : AppLineIcon(
                                                    AppIcons.declined,
                                                    size: AppIconSize.inline,
                                                    color: _isQuoting
                                                        ? AppColors.textDisabled
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                            label: Text(
                                              _isDeclining
                                                  ? 'Declinando…'
                                                  : 'Declinar',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.hankenGrotesk(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.textSecondary,
                                              disabledForegroundColor:
                                                  AppColors.textDisabled,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8),
                                              side: const BorderSide(
                                                color: AppColors.border,
                                                width: 1.5,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(32),
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      const Spacer(),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SizedBox(
                                        height: 48,
                                        child: OutlinedButton.icon(
                                          key:
                                              const Key('quote-inquiry-button'),
                                          onPressed: _isQuoting ||
                                                  _quoteEditorOpen ||
                                                  _isDeclining
                                              ? null
                                              : () => _quoteFromChat(
                                                    detailsAsync
                                                        .valueOrNull!.offerId!,
                                                    presentSubcategoryPath(
                                                      categoryName: detailsAsync
                                                          .valueOrNull!
                                                          .categoryName,
                                                      subcategoryName:
                                                          detailsAsync
                                                              .valueOrNull!
                                                              .subcategoryName,
                                                      isCatchAll: detailsAsync
                                                          .valueOrNull!
                                                          .subcategoryIsCatchAll,
                                                      audience:
                                                          SubcategoryPresentationAudience
                                                              .store,
                                                      fallback: 'la solicitud',
                                                    ),
                                                    detailsAsync
                                                        .valueOrNull!.threadId,
                                                    detailsAsync
                                                        .valueOrNull!.quantity,
                                                  ),
                                          icon: _isQuoting
                                              ? SizedBox.square(
                                                  dimension: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    value: MediaQuery
                                                            .disableAnimationsOf(
                                                                context)
                                                        ? 0.5
                                                        : null,
                                                    strokeWidth: 2,
                                                    color: AppColors.primary,
                                                  ),
                                                )
                                              : AppLineIcon(
                                                  AppIcons.offer,
                                                  size: AppIconSize.inline,
                                                  color: _isDeclining
                                                      ? AppColors.textDisabled
                                                      : AppColors.primary,
                                                ),
                                          label: Text(
                                            _isQuoting
                                                ? 'Cotizando…'
                                                : 'Cotizar',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.hankenGrotesk(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.primary,
                                            disabledForegroundColor:
                                                AppColors.textDisabled,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8),
                                            side: BorderSide(
                                              color: _isQuoting || _isDeclining
                                                  ? AppColors.border
                                                  : AppColors.primary,
                                              width: 1.5,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(32),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            if (_unavailableFailure == null &&
                                details?.offerStatus == 'BOUGHT' &&
                                details?.offerId != null)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: constraints.maxHeight * .50,
                                ),
                                child: SingleChildScrollView(
                                  primary: false,
                                  child: _buildSaleConsensus(
                                    details!,
                                    isStore: isStore,
                                    refreshing: detailsAsync.isLoading ||
                                        detailsAsync.hasError,
                                  ),
                                ),
                              ),

                            // ── Active Offer Header ─────────────────────────────────────────
                            if (_unavailableFailure == null &&
                                (detailsAsync.valueOrNull ?? _purchaseSnapshot)
                                        ?.hasQuote ==
                                    true)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                    maxHeight: constraints.maxHeight *
                                        (details?.offerStatus == 'BOUGHT'
                                            ? .32
                                            : .60)),
                                child: SingleChildScrollView(
                                  key: const Key('active-offer-scroll'),
                                  child: ActiveOfferHeaderCard(
                                    details: (detailsAsync.valueOrNull ??
                                        _purchaseSnapshot)!,
                                    isStore: isStore,
                                    sellerControl:
                                        isStore && request?.offerId != null
                                            ? StoreSellersScope.maybeOf(context)
                                                ?.offerSeller(
                                                    request!.offerId!,
                                                    request.seller,
                                                    request.canChangeSeller)
                                            : null,
                                    updateNotice: widget.reviewOfferUpdate ||
                                            (detailsAsync.hasError &&
                                                !_mustRefreshOffer)
                                        ? OfferUpdatedNotice(
                                            actualUpdate:
                                                widget.reviewOfferUpdate,
                                            fields: widget.updatedFields,
                                            loading: detailsAsync.isLoading,
                                            failed: detailsAsync.hasError,
                                            onRetry: () => ref.invalidate(
                                                chatConversationDetailsProvider(
                                                    widget.conversationId)))
                                        : null,
                                    requestPhotoUrls: requestPhotos,
                                    requestPhotosLoading:
                                        requestAsync?.isLoading == true &&
                                            !requestAsync!.hasValue,
                                    requestPhotosFailed:
                                        requestAsync?.hasError == true ||
                                            (requestAsync?.hasValue == true &&
                                                request == null),
                                    onRetryRequestPhotos: requestKey == null
                                        ? null
                                        : () => ref.invalidate(
                                            requestDetailProvider(requestKey)),
                                    isBuying: _isBuying,
                                    requiresPriceRefresh: _mustRefreshOffer,
                                    onBuyPressed: (widget.reviewOfferUpdate &&
                                                detailsAsync.isLoading) ||
                                            (detailsAsync.hasError &&
                                                !_mustRefreshOffer)
                                        ? null
                                        : () => _buyOffer(
                                            (detailsAsync.valueOrNull ??
                                                _purchaseSnapshot)!),
                                    onReviewPressed: () async {
                                      final details = detailsAsync.valueOrNull!;
                                      final res = await context.push<bool>(
                                        RouteNames.reviewEditorPath(
                                          targetId: details.storeUserId,
                                          offerId: details.offerId,
                                          conversationId: widget.conversationId,
                                          providerName: details.participantName,
                                        ),
                                      );
                                      if (res == true && mounted) {
                                        ref.invalidate(
                                            chatConversationDetailsProvider(
                                                widget.conversationId));
                                        ref.invalidate(myConversationsProvider);
                                      }
                                    },
                                  ),
                                ),
                              ),

                            // ── Messages feed ─────────────────────────────────────────────
                            Expanded(
                              child: _unavailableFailure != null
                                  ? CustomScrollView(
                                      controller: _scrollController,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      slivers: [
                                        SliverToBoxAdapter(
                                          child: Semantics(
                                            liveRegion: true,
                                            child: Container(
                                              width: double.infinity,
                                              color: Colors.white,
                                              padding: const EdgeInsets.all(16),
                                              child: Text(
                                                _unavailableFailure!.message,
                                                style:
                                                    GoogleFonts.hankenGrotesk(
                                                        color: AppColors
                                                            .textPrimary,
                                                        fontSize: 16),
                                              ),
                                            ),
                                          ),
                                        ),
                                        SliverToBoxAdapter(
                                            child: _historyFooter(history)),
                                        messagesAsync.when(
                                          loading: () =>
                                              const SliverToBoxAdapter(
                                                  child:
                                                      MessageBubbleSkeleton()),
                                          error: (_, __) => SliverToBoxAdapter(
                                            child: _ChatMessagesError(
                                                onRetry: () => ref.invalidate(
                                                    chatMessagesProvider(widget
                                                        .conversationId))),
                                          ),
                                          data: (messages) {
                                            final chronological =
                                                messages.reversed.toList();
                                            return SliverPadding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 18,
                                                      vertical: 16),
                                              sliver: SliverList.builder(
                                                itemCount: chronological.length,
                                                itemBuilder: (context, index) =>
                                                    ChatMessageBubble(
                                                        message: chronological[
                                                            index],
                                                        senderNameOverride: hideBuyerIdentity
                                                            ? BuyerIdentity.alias(details
                                                                    ?.participantName ??
                                                                chronological[
                                                                        index]
                                                                    .senderName)
                                                            : null),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    )
                                  : messagesAsync.when(
                                      loading: () => ListView(
                                        reverse: true,
                                        keyboardDismissBehavior:
                                            ScrollViewKeyboardDismissBehavior
                                                .onDrag,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 18, vertical: 16),
                                        children: const [
                                          MessageBubbleSkeleton(),
                                          MessageBubbleSkeleton(
                                              alignRight: true),
                                          MessageBubbleSkeleton(),
                                        ],
                                      ),
                                      error: (_, __) => _ChatMessagesError(
                                        onRetry: () => ref.invalidate(
                                          chatMessagesProvider(
                                              widget.conversationId),
                                        ),
                                      ),
                                      data: (messages) {
                                        if (messages.isEmpty) {
                                          return _EmptyChatState(
                                            participantName: participantName,
                                          );
                                        }
                                        return ListView.builder(
                                          controller: _scrollController,
                                          reverse: true,
                                          keyboardDismissBehavior:
                                              ScrollViewKeyboardDismissBehavior
                                                  .onDrag,
                                          physics:
                                              const BouncingScrollPhysics(),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 18, vertical: 16),
                                          itemCount: messages.length +
                                              (history.hasMore ||
                                                      history.error != null
                                                  ? 1
                                                  : 0),
                                          itemBuilder: (context, index) {
                                            if (index == messages.length) {
                                              return _historyFooter(history);
                                            }
                                            final message = messages[index];
                                            return ChatMessageBubble(
                                              message: message,
                                              senderNameOverride: hideBuyerIdentity
                                                  ? BuyerIdentity.alias(details
                                                          ?.participantName ??
                                                      message.senderName)
                                                  : null,
                                            );
                                          },
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ))),
            // Cápsula de escritura + acción circular, como un chat móvil.
            ChatMessageComposer(
              controller: _messageController,
              focusNode: _messageFocusNode,
              canSend: _canSend,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  final String? participantName;

  const _EmptyChatState({this.participantName});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const verticalPadding = 48.0;
        final minContentHeight = constraints.maxHeight > verticalPadding
            ? constraints.maxHeight - verticalPadding
            : 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minContentHeight),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLineIcon(
                    AppIcons.message,
                    size: AppIconSize.feature,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Inicia la conversación',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.hankenGrotesk(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    participantName == null
                        ? 'Escribe un mensaje para conversar sobre esta oferta.'
                        : 'Escribe a $participantName para conversar sobre esta oferta.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.hankenGrotesk(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChatMessagesError extends StatelessWidget {
  final VoidCallback onRetry;

  const _ChatMessagesError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLineIcon(
              AppIcons.connectivityError,
              size: AppIconSize.feature,
              color: AppColors.errorInk,
            ),
            const SizedBox(height: 12),
            Text(
              'No pudimos cargar los mensajes',
              textAlign: TextAlign.center,
              style: GoogleFonts.hankenGrotesk(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Revisa tu conexión e inténtalo de nuevo.',
              textAlign: TextAlign.center,
              style: GoogleFonts.hankenGrotesk(
                fontSize: 14,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const AppLineIcon(
                  AppIcons.retry,
                  size: AppIconSize.inline,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Reintentar',
                  style: GoogleFonts.hankenGrotesk(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
