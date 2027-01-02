import 'package:dio/dio.dart';
import '../models/taxpayer_models.dart';
import 'taxpayer_parser.dart';

class ServerDefaults {
  static const String baseUrl = 'http://87.106.100.187:6457';
  static const String appKey = 'nxs-secret-2027';
}

class _CacheEntry {
  final TaxpayerRecord record;
  final DateTime expiry;
  _CacheEntry(this.record, this.expiry);
}

class TaxpayerLookupClient {
  final Dio _dio;
  final String appKey;
  final Map<String, _CacheEntry> _memoryCache = {};

  TaxpayerLookupClient({
    String baseUrl = ServerDefaults.baseUrl,
    this.appKey = ServerDefaults.appKey,
  }) : _dio = Dio(BaseOptions(
          baseUrl: baseUrl.replaceAll(RegExp(r'/+\$'), ''),
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          headers: {'Accept': 'application/json'},
        ));

  Future<TaxpayerRecord> lookupByTaxId(String rawTaxId, {bool forceRefresh = false}) async {
    final digits = normalizeDigits(rawTaxId);
    final taxId = digits.length > 9 ? digits.substring(0, 9) : digits;
    if (taxId.length != 9) {
      throw ArgumentError('الرقم الضريبي يجب أن يكون 9 أرقام');
    }

    if (!forceRefresh) {
      final cached = _memoryCache[taxId];
      if (cached != null && DateTime.now().isBefore(cached.expiry)) {
        return cached.record;
      }
    }

    final response = await _dio.get<String>(
      '/api/taxpayer/$taxId',
      options: Options(
        headers: {'x-nxs-key': appKey},
        responseType: ResponseType.plain,
      ),
    );

    final rawBody = response.data ?? '';
    final record = parseTaxpayerJson(rawBody, taxId);
    _memoryCache[taxId] = _CacheEntry(record, DateTime.now().add(const Duration(minutes: 10)));
    return record;
  }
}
