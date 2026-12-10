import 'package:dio/dio.dart';
import '../../../core/network/interceptors/logging_interceptor.dart';
import '../domain/shared_request.dart';

class ReceivedSearchesApi implements ReceivedSearches {
  ReceivedSearchesApi(this._client)
      : _base = Uri.parse(_client.options.baseUrl);
  final Uri _base;
  final Dio _client;
  static const _path = 'me/shared-searches';
  static final _options = Options(followRedirects: false, extra: {
    LoggingInterceptor.sensitiveRequest: true,
    LoggingInterceptor.sensitiveResponse: true,
  });

  Future<T> _request<T>(
      Future<Response<dynamic>> call, T Function(dynamic) decode) async {
    try {
      final response = await call;
      return decode(response.data);
    } on DioException catch (e) {
      throw switch (e.response?.statusCode) {
        400 || 404 || 410 => SharedRequestProblem.unavailable,
        429 => SharedRequestProblem.busy,
        null => SharedRequestProblem.connection,
        _ => SharedRequestProblem.invalidResponse,
      };
    } on TypeError {
      throw SharedRequestProblem.invalidResponse;
    } on FormatException {
      throw SharedRequestProblem.invalidResponse;
    }
  }

  @override
  Future<OpenedSearch> openLink(String token) {
    if (token.length != 43 || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(token)) {
      return Future.error(SharedRequestProblem.unavailable);
    }
    return _open('$_path/open', {'token': token});
  }

  @override
  Future<OpenedSearch> reopen(String requestId) =>
      _open('$_path/$requestId/open', null);

  Future<OpenedSearch> _open(String path, Map<String, String>? data) =>
      _request(
          _client.put(path, data: data, options: _options),
          (json) => (
                requestId: json['requestId'] as String,
                firstOpen: json['firstOpen'] as bool
              ));

  @override
  Future<ReceivedPage> list(int page) => _request(
      _client.get(_path, queryParameters: {'page': page}, options: _options),
      (json) => (
            items: (json['items'] as List)
                .map((row) => (
                      id: row['requestId'] as String,
                      title: row['title'] as String,
                      vehicle: row['vehicle'] as String,
                      status: row['status'] as String
                    ))
                .toList(),
            hasNext: json['hasNext'] as bool,
          ));

  @override
  Future<SharedRequest> read(String requestId, {required int page}) => _request(
      _client.get('$_path/$requestId',
          queryParameters: {'page': page}, options: _options),
      (raw) => _decode(raw, page));

  SharedRequest _decode(Object? raw, int page) {
    final data = _map(raw), request = _map(data['request']);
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
