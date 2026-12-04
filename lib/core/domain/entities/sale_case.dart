import 'package:equatable/equatable.dart';

class SaleCase extends Equatable {
  final String id;
  final String kind;
  final String status;
  final String openedBy;
  final String openedByUserId;
  final String? reasonCode;
  final String? reasonLabel;
  final String? reasonNote;
  final DateTime openedAt;
  final DateTime? responseDeadlineAt;
  final String? counterpartyAction;
  final String? counterpartyNote;
  final DateTime? counterpartyRespondedAt;
  final int? buyerPostPurchaseMsgCount;
  final String? escalationReason;
  final DateTime? escalatedAt;
  final bool discrepancyFlag;
  final String? resolutionNote;
  final DateTime? resolvedAt;

  const SaleCase({
    required this.id,
    required this.kind,
    required this.status,
    required this.openedBy,
    required this.openedByUserId,
    this.reasonCode,
    this.reasonLabel,
    this.reasonNote,
    required this.openedAt,
    this.responseDeadlineAt,
    this.counterpartyAction,
    this.counterpartyNote,
    this.counterpartyRespondedAt,
    this.buyerPostPurchaseMsgCount,
    this.escalationReason,
    this.escalatedAt,
    this.discrepancyFlag = false,
    this.resolutionNote,
    this.resolvedAt,
  });

  bool get isAwaitingCounterparty => status == 'AWAITING_COUNTERPARTY';
  bool get isEscalated => status == 'ESCALATED_TO_ADMIN';
  bool get isStoreCancelRequest => kind == 'STORE_CANCEL_REQUEST';
  bool get isBuyerCancelRequest => kind == 'BUYER_CANCEL_REQUEST';
  bool get isDeliveryObjection => kind == 'DELIVERY_OBJECTION';

  /// True when the viewer (`isStore`) is the counterparty who must respond.
  bool isAwaitingMyResponse({required bool isStore}) {
    if (!isAwaitingCounterparty) return false;
    return isStore ? isBuyerCancelRequest : isStoreCancelRequest;
  }

  /// True when the viewer opened the pending request and can still withdraw it.
  bool canWithdraw({required bool isStore}) {
    if (!isAwaitingCounterparty) return false;
    return isStore ? isStoreCancelRequest : isBuyerCancelRequest;
  }

  @override
  List<Object?> get props => [
        id,
        kind,
        status,
        openedBy,
        openedByUserId,
        reasonCode,
        reasonLabel,
        reasonNote,
        openedAt,
        responseDeadlineAt,
        counterpartyAction,
        counterpartyNote,
        counterpartyRespondedAt,
        buyerPostPurchaseMsgCount,
        escalationReason,
        escalatedAt,
        discrepancyFlag,
        resolutionNote,
        resolvedAt,
      ];
}
