import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import '../models/taxpayer_models.dart';
import '../services/local_store.dart';
import '../services/taxpayer_client.dart';
import '../services/taxpayer_parser.dart';
import '../theme/eshtraky_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _store = LocalStore();
  final _screenshotController = ScreenshotController();
  TaxpayerLookupClient _client = TaxpayerLookupClient();

  PrivacySettings _privacy = const PrivacySettings();
  List<TaxpayerRecord> _history = [];
  TaxpayerRecord? _current;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait([
      _store.loadHistory(),
      _store.loadPrivacy(),
      _store.loadServerConfig(),
    ]);
    final serverCfg = results[2] as (String, String);
    setState(() {
      _history = results[0] as List<TaxpayerRecord>;
      _privacy = results[1] as PrivacySettings;
      _client = TaxpayerLookupClient(baseUrl: serverCfg.$1, appKey: serverCfg.$2);
      if (_history.isNotEmpty) _current = _history.first;
    });
  }

  Future<void> _lookup({bool forceRefresh = false}) async {
    final raw = _controller.text.trim();
    final digits = normalizeDigits(raw);
    if (digits.length != 9) {
      setState(() => _error = 'أدخل رقمًا ضريبيًا مكوّنًا من 9 أرقام');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final record = await _client.lookupByTaxId(digits, forceRefresh: forceRefresh);
      final updated = [record, ..._history.where((r) => r.taxId != record.taxId)].take(50).toList();
      await _store.saveHistory(updated);
      setState(() {
        _current = record;
        _history = updated;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم نسخ $label'), duration: const Duration(milliseconds: 900)),
    );
  }

  Future<void> _exportReceiptCard() async {
    if (_current == null) return;
    final bytes = await _screenshotController.capture(pixelRatio: 2.5);
    if (bytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/nxs_receipt_${_current!.taxId}.png');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'بطاقة استعلام اشتراكي برو');
  }

  void _openPrivacySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: EshtrakyTheme.surfaceCard,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('إعدادات الخفاء والخصوصية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SwitchListTile(
                title: const Text('تفعيل وضع الخفاء الشامل'),
                value: _privacy.enabled,
                onChanged: (v) async {
                  final next = _privacy.copyWith(enabled: v);
                  await _store.savePrivacy(next);
                  setModal(() => _privacy = next);
                  setState(() => _privacy = next);
                },
              ),
              SwitchListTile(
                title: const Text('إخفاء الأسماء'),
                value: _privacy.hideNames,
                onChanged: (v) async {
                  final next = _privacy.copyWith(hideNames: v);
                  await _store.savePrivacy(next);
                  setModal(() => _privacy = next);
                  setState(() => _privacy = next);
                },
              ),
              SwitchListTile(
                title: const Text('إخفاء الأرقام الضريبية'),
                value: _privacy.hideTaxIds,
                onChanged: (v) async {
                  final next = _privacy.copyWith(hideTaxIds: v);
                  await _store.savePrivacy(next);
                  setModal(() => _privacy = next);
                  setState(() => _privacy = next);
                },
              ),
              SwitchListTile(
                title: const Text('إخفاء JSON الخام'),
                value: _privacy.hideRawJson,
                onChanged: (v) async {
                  final next = _privacy.copyWith(hideRawJson: v);
                  await _store.savePrivacy(next);
                  setModal(() => _privacy = next);
                  setState(() => _privacy = next);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rec = _current;
    final stealth = _privacy.enabled;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: EshtrakyTheme.bgVoid,
          title: const Text('اشتراكي برو · NXS', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              icon: Icon(stealth ? Icons.visibility_off : Icons.visibility),
              tooltip: stealth ? 'خفاء نشط' : 'خفاء متوقف',
              onPressed: _openPrivacySheet,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    maxLength: 12,
                    decoration: const InputDecoration(
                      counterText: '',
                      hintText: 'الرقم الضريبي (9 أرقام)',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _lookup(),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: EshtrakyTheme.accentInverse,
                    foregroundColor: EshtrakyTheme.bgVoid,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _loading ? null : () => _lookup(),
                  child: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('استعلام', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 16),
            if (rec != null)
              Screenshot(
                controller: _screenshotController,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                (stealth && _privacy.hideNames) ? maskValue(rec.name, keepEnd: 4) : rec.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy_rounded, size: 20),
                              onPressed: () => _copy('الاسم', rec.name),
                            ),
                          ],
                        ),
                        const Divider(color: EshtrakyTheme.borderHairline),
                        _row('الرقم الضريبي', (stealth && _privacy.hideTaxIds) ? maskValue(rec.taxId) : formatTaxIdSpaced(rec.taxId), rec.taxId),
                        _row('الحالة', rec.status, rec.status),
                        _row('النشاط', (stealth && _privacy.hideBusinessDetails) ? maskValue(rec.activity) : rec.activity, rec.activity),
                        _row('القطاع', rec.sector, rec.sector),
                        _row('البريد', (stealth && _privacy.hideEmails) ? maskValue(rec.email) : rec.email, rec.email),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _exportReceiptCard,
                                icon: const Icon(Icons.ios_share_rounded, size: 18),
                                label: const Text('تصدير بطاقة'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _lookup(forceRefresh: true),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('تحديث'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('السجل المحلي (${_history.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (_history.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await _store.clearHistory();
                      setState(() {
                        _history = [];
                        _current = null;
                      });
                    },
                    child: const Text('مسح'),
                  ),
              ],
            ),
            ..._history.map((item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text((stealth && _privacy.hideNames) ? maskValue(item.name) : item.name),
                  subtitle: Text((stealth && _privacy.hideTaxIds) ? maskValue(item.taxId) : formatTaxIdSpaced(item.taxId)),
                  trailing: Text(item.time, style: const TextStyle(fontSize: 11, color: EshtrakyTheme.inkMuted)),
                  onTap: () => setState(() => _current = item),
                )),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String display, String rawCopy) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 105, child: Text(label, style: const TextStyle(color: EshtrakyTheme.inkMuted))),
          Expanded(child: Text(display, style: const TextStyle(fontWeight: FontWeight.w600))),
          InkWell(
            onTap: () => _copy(label, rawCopy),
            child: const Icon(Icons.copy_rounded, size: 16, color: EshtrakyTheme.inkMuted),
          ),
        ],
      ),
    );
  }
}
