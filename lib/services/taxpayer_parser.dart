import 'dart:convert';
import '../models/taxpayer_models.dart';

String normalizeDigits(String raw) {
  const map = {
    '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
    '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
    '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4',
    '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9',
  };
  final buf = StringBuffer();
  for (final ch in raw.runes) {
    final s = String.fromCharCode(ch);
    buf.write(map[s] ?? (RegExp(r'[0-9]').hasMatch(s) ? s : ''));
  }
  return buf.toString();
}

String formatTaxIdSpaced(String raw) {
  final d = normalizeDigits(raw);
  final digits = d.length > 9 ? d.substring(0, 9) : d;
  final parts = <String>[];
  for (var i = 0; i < digits.length; i += 3) {
    parts.add(digits.substring(i, i + 3 > digits.length ? digits.length : i + 3));
  }
  return parts.join(' ');
}

String maskValue(String value, {int keepEnd = 3}) {
  if (value.isEmpty || value == 'غير متوفر') return value;
  if (value.length <= keepEnd) return '***';
  return '${'*' * (value.length - keepEnd)}${value.substring(value.length - keepEnd)}';
}

String currentLookupTimestamp() {
  final now = DateTime.now();
  final period = now.hour < 12 ? 'صباحًا' : 'مساءً';
  final h12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final min = now.minute.toString().padLeft(2, '0');
  return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} · $h12:$min $period';
}

dynamic _extractNode(dynamic root) {
  if (root is! Map<String, dynamic>) return <String, dynamic>{};
  for (final key in ['items', 'data', 'result']) {
    final v = root[key];
    if (v is List && v.isNotEmpty && v.first is Map<String, dynamic>) {
      return v.first;
    }
  }
  for (final key in ['data', 'taxpayer', 'result']) {
    if (root[key] is Map<String, dynamic>) return root[key];
  }
  return root;
}

String _findString(dynamic node, List<String> keys, {int depth = 0}) {
  if (depth > 4 || node == null) return '';
  if (node is Map<String, dynamic>) {
    for (final k in keys) {
      final v = node[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    for (final v in node.values) {
      final found = _findString(v, keys, depth: depth + 1);
      if (found.isNotEmpty) return found;
    }
  } else if (node is List) {
    for (final item in node) {
      final found = _findString(item, keys, depth: depth + 1);
      if (found.isNotEmpty) return found;
    }
  }
  return '';
}

TaxpayerRecord parseTaxpayerJson(String rawJson, String fallbackTaxId, [String? time]) {
  final cleanTaxId = normalizeDigits(fallbackTaxId);
  final stamp = (time != null && time.isNotEmpty) ? time : currentLookupTimestamp();
  try {
    final decoded = jsonDecode(rawJson);
    final node = _extractNode(decoded);
    final name = _findString(node, ['name', 'taxpayerName', 'arabicName', 'companyName']);
    final status = _findString(node, ['status', 'taxpayerStatus', 'registrationStatus']);
    final activity = _findString(node, ['activityName', 'mainActivity', 'activity']);
    final email = _findString(node, ['email', 'contactEmail']);
    final sector = _findString(node, ['sector', 'sectorName', 'taxAuthority']);

    final branches = <TaxpayerBranchItem>[];
    final rawBranches = node['branches'] ?? node['addressList'];
    if (rawBranches is List) {
      for (final b in rawBranches) {
        if (b is Map<String, dynamic>) {
          final acts = <TaxpayerActivityItem>[];
          final rawActs = b['activities'];
          if (rawActs is List) {
            for (final a in rawActs) {
              if (a is Map<String, dynamic>) {
                acts.add(TaxpayerActivityItem(
                  name: (a['name'] ?? a['description'] ?? 'نشاط').toString(),
                  code: (a['code'] ?? '').toString(),
                  from: (a['activeFrom'] ?? a['from'] ?? '').toString(),
                  to: (a['activeTo'] ?? a['to'] ?? 'ساري').toString(),
                ));
              }
            }
          }
          branches.add(TaxpayerBranchItem(
            branchCode: (b['branchCode'] ?? b['code'] ?? '0').toString(),
            branchInternalId: (b['branchInternalId'] ?? '').toString(),
            startDate: (b['startDate'] ?? '').toString(),
            fullAddress: _findString(b, ['fullAddress', 'address', 'street', 'governorate']),
            activities: acts,
          ));
        }
      }
    }

    return TaxpayerRecord(
      name: name.isEmpty ? 'ممول غير مسمى' : name,
      taxId: cleanTaxId.isEmpty ? _findString(node, ['rin', 'taxId']) : cleanTaxId,
      status: status.isEmpty ? 'غير محدد' : status,
      activity: activity.isEmpty ? 'غير محدد' : activity,
      email: email.isEmpty ? 'غير متوفر' : email,
      sector: sector.isEmpty ? 'غير متوفر' : sector,
      branches: branches,
      time: stamp,
      rawJson: rawJson,
    );
  } catch (_) {
    return TaxpayerRecord(
      name: 'تعذر تحليل الاستجابة',
      taxId: cleanTaxId,
      status: 'غير محدد',
      activity: 'غير محدد',
      time: stamp,
      rawJson: rawJson,
    );
  }
}
