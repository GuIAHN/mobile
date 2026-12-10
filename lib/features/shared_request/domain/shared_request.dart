/// Only fields returned by the public capability link; never a private search ID.
class SharedRequest {
  const SharedRequest({
    required this.title,
    required this.vehicle,
    required this.quantity,
    required this.status,
    required this.photos,
    required this.quotes,
    required this.page,
    required this.pageSize,
    required this.total,
    this.category,
    this.partType,
    this.description,
    this.expiresAt,
  });
  final String title, vehicle, status;
  final String? category, partType, description;
  final DateTime? expiresAt;
  final int quantity, page, pageSize, total;
  final List<String> photos;
  final List<SharedQuote> quotes;
  bool get hasNext => page * pageSize < total && page < 100000;
}

class SharedQuote {
  const SharedQuote(
      {required this.alias,
      required this.quantity,
      required this.subtotal,
      required this.total,
      required this.historical,
      required this.changed,
      this.brand,
      this.unitPrice,
      this.delivery});
  final String alias;
  final String? brand;
  final int quantity;
  final double subtotal, total;
  final double? unitPrice, delivery;
  final bool historical, changed;
}

enum SharedRequestProblem implements Exception {
  unavailable,
  busy,
  connection,
  invalidResponse
}

typedef ReceivedSummary = ({
  String id,
  String title,
  String vehicle,
  String status
});
typedef ReceivedPage = ({List<ReceivedSummary> items, bool hasNext});
typedef OpenedSearch = ({String requestId, bool firstOpen});

abstract interface class ReceivedSearches {
  Future<SharedRequest> read(String requestId, {required int page});
  Future<OpenedSearch> openLink(String token);
  Future<OpenedSearch> reopen(String requestId);
  Future<ReceivedPage> list(int page);
}

String sharedStatusLabel(String value) => switch (value) {
      'OPEN' => 'Abierta',
      'CLOSED' => 'Cerrada',
      'EXPIRED' => 'Vencida',
      'CANCELED' || 'CANCELLED' => 'Cancelada',
      _ => 'Estado no disponible',
    };
