import '../../domain/entities/sale_case.dart';

class SaleCaseModel extends SaleCase {
  const SaleCaseModel({
    required super.id,
    required super.kind,
    required super.status,
    required super.openedBy,
    required super.openedByUserId,
    super.reasonCode,
    super.reasonLabel,
    super.reasonNote,
    required super.openedAt,
    super.responseDeadlineAt,
    super.counterpartyAction,
    super.counterpartyNote,
    super.counterpartyRespondedAt,
    super.buyerPostPurchaseMsgCount,
    super.escalationReason,
    super.escalatedAt,
    super.discrepancyFlag,
    super.resolutionNote,
    super.resolvedAt,
  });

  static SaleCaseModel? maybeFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = json['id']?.toString();
    final kind = json['kind']?.toString();
    final status = json['status']?.toString();

    DateTime? parseDate(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    int? parseInt(dynamic v) => v == null
        ? null
        : (v is int ? v : (v is num ? v.toInt() : int.tryParse(v.toString())));

    final openedAt = parseDate(json['openedAt']);
    if (id == null || kind == null || status == null || openedAt == null) {
      return null;
    }

    return SaleCaseModel(
      id: id,
      kind: kind,
      status: status,
      openedBy: json['openedBy']?.toString() ?? 'BUYER',
      openedByUserId: json['openedByUserId']?.toString() ?? '',
      reasonCode: json['reasonCode'] as String?,
      reasonLabel: json['reasonLabel'] as String?,
      reasonNote: json['reasonNote'] as String?,
      openedAt: openedAt,
      responseDeadlineAt: parseDate(json['responseDeadlineAt']),
      counterpartyAction: json['counterpartyAction'] as String?,
      counterpartyNote: json['counterpartyNote'] as String?,
      counterpartyRespondedAt: parseDate(json['counterpartyRespondedAt']),
      buyerPostPurchaseMsgCount: parseInt(json['buyerPostPurchaseMsgCount']),
      escalationReason: json['escalationReason'] as String?,
      escalatedAt: parseDate(json['escalatedAt']),
      discrepancyFlag: json['discrepancyFlag'] == true,
      resolutionNote: json['resolutionNote'] as String?,
      resolvedAt: parseDate(json['resolvedAt']),
    );
  }
}
