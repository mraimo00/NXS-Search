import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/taxpayer_models.dart';
import 'taxpayer_parser.dart';

class LocalStore {
  static const _historyKey = 'nxs_eshtraky_history_v1';
  static const _privacyKey = 'nxs_eshtraky_privacy_v1';
  static const _serverUrlKey = 'nxs_eshtraky_server_url';
  static const _serverKeyKey = 'nxs_eshtraky_server_key';
  static const _maxHistory = 50;

  Future<List<TaxpayerRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.take(_maxHistory).map((item) {
        final map = item as Map<String, dynamic>;
        final taxId = (map['taxId'] ?? '').toString();
        final time = (map['time'] ?? '').toString();
        final rawJson = (map['rawJson'] ?? '').toString();
        return parseTaxpayerJson(rawJson, taxId, time);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<TaxpayerRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(records.take(_maxHistory).map((r) => r.toJson()).toList());
    await prefs.setString(_historyKey, encoded);
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<PrivacySettings> loadPrivacy() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_privacyKey);
    if (raw == null || raw.isEmpty) return const PrivacySettings();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return PrivacySettings(
        enabled: m['enabled'] ?? false,
        hideNames: m['hideNames'] ?? true,
        hideTaxIds: m['hideTaxIds'] ?? true,
        hideEmails: m['hideEmails'] ?? true,
        hideAddresses: m['hideAddresses'] ?? true,
        hideBusinessDetails: m['hideBusinessDetails'] ?? false,
        hideRawJson: m['hideRawJson'] ?? true,
        protectScreenCapture: m['protectScreenCapture'] ?? true,
      );
    } catch (_) {
      return const PrivacySettings();
    }
  }

  Future<void> savePrivacy(PrivacySettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_privacyKey, jsonEncode({
      'enabled': s.enabled,
      'hideNames': s.hideNames,
      'hideTaxIds': s.hideTaxIds,
      'hideEmails': s.hideEmails,
      'hideAddresses': s.hideAddresses,
      'hideBusinessDetails': s.hideBusinessDetails,
      'hideRawJson': s.hideRawJson,
      'protectScreenCapture': s.protectScreenCapture,
    }));
  }

  Future<(String url, String key)> loadServerConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      prefs.getString(_serverUrlKey) ?? 'http://87.106.100.187:6457',
      prefs.getString(_serverKeyKey) ?? 'nxs-secret-2027',
    );
  }

  Future<void> saveServerConfig(String url, String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrlKey, url.trim());
    await prefs.setString(_serverKeyKey, key.trim());
  }
}
