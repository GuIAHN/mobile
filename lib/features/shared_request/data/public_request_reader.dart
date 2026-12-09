import 'package:dio/dio.dart';
import '../domain/shared_request.dart';

/// Deliberately separate from the signed-in client: no auth, cookie jar,
/// refresh interceptors, logging, cache or redirects carrying the link.
class PublicRequestReader implements SharedRequestReader {
  PublicRequestReader(String apiBase)
      : _base = Uri.parse(apiBase),
        _client = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          followRedirects: false,
          validateStatus: (_) => true,
          headers: {'Accept': 'application/json'},
        ));
  final Uri _base;
  final Dio _client;
  static final _tokenFormat = RegExp(r'^[A-Za-z0-9_-]{43}$');
  void close() => _client.close(force: true);

  @override
  Future<SharedRequest> read(String token, {required int page}) async {
    if (token.length != 43 ||
        !_tokenFormat.hasMatch(token) ||
        page < 1 ||
        page > 100000) {
      throw SharedRequestProblem.unavailable;
    }
    final uri = _base.replace(pathSegments: [
      ..._base.pathSegments.where((s) => s.isNotEmpty),
      'public',
      'searches',
      token,
    ], queryParameters: {
      'page': page.toString()
    });
    try {
      final response = await _client.getUri<Object?>(uri);
      switch (response.statusCode) {
        case 404:
        case 410:
          throw SharedRequestProblem.unavailable;
        case 429:
          throw SharedRequestProblem.busy;
        case 200:
          return _decode(response.data, page);
        default:
          throw SharedRequestProblem.invalidResponse;
      }
    } on DioException {
      // Never propagate requestOptions (it includes the capability token).
      throw SharedRequestProblem.connection;
    } on TypeError {
      throw SharedRequestProblem.invalidResponse;
    } on FormatException {
      throw SharedRequestProblem.invalidResponse;
    }
  }

  SharedRequest _decode(Object? raw, int page) {
    final data = _map(_map(raw)['data']), request = _map(data['request']);
    final vehicle = _map(request['vehicle']), quotes = _map(data['quotes']);
    final photos = request['photoUrls'] as List,
        items = quotes['items'] as List;
    final pageSize = quotes['pageSize'] as int, total = quotes['total'] as int;
    if (quotes['page'] != page || pageSize < 1 || total < 0) {
      throw SharedRequestProblem.invalidResponse;
    }
    return SharedRequest(
        title: request['subcategory'] as String,
        quantity: request['quantity'] as int,
        category: request['category'] as String?,
        partType: request['partType'] as String?,
        description: request['details'] as String?,
        status: request['status'] as String,
        expiresAt: DateTime.tryParse(request['expiresAt'] as String? ?? ''),
        vehicle: [
          vehicle['brand'],
          vehicle['model'],
          vehicle['year'],
          vehicle['motor']
        ].where((v) => v != null && v.toString().trim().isNotEmpty).join(' '),
        photos: List.unmodifiable(
            photos.whereType<String>().map(_photo).whereType<String>()),
        quotes: List.unmodifiable(items.map((item) {
          final q = _map(item);
          return SharedQuote(
              alias: q['storeAlias'] as String,
              quantity: q['quantity'] as int,
              brand: q['spareBrand'] as String?,
              unitPrice: (q['unitPrice'] as num?)?.toDouble(),
              subtotal: (q['price'] as num).toDouble(),
              delivery: (q['deliveryCost'] as num?)?.toDouble(),
              total: (q['totalCost'] as num).toDouble(),
              historical: q['isHistorical'] == true,
              changed: q['requestChangedSinceQuote'] == true);
        })),
        page: page,
        pageSize: pageSize,
        total: total);
  }

  String? _photo(String raw) {
    if (raw.trim().isEmpty) return null;
    final parsed = Uri.tryParse(raw.trim());
    if (parsed == null) return null;
    // Upload paths without a leading slash are also relative to the CDN/API
    // origin, not to its /api/ route.
    final uri = _base.resolve('/').resolveUri(parsed);
    if ((uri.scheme != 'https' &&
            !(uri.scheme == 'http' &&
                _base.scheme == 'http' &&
                uri.host == _base.host)) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri.toString();
  }

  static Map<String, dynamic> _map(Object? v) => v as Map<String, dynamic>;
}
