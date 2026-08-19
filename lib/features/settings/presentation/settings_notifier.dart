import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class SettingsState {
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String storeLogo;
  final String commercialRegistration;
  final String printerPort;
  final String labelPrinter;
  final String currency;
  final bool printerConfigured;

  /// When true, scanning a product with no supermarket stock shows a warning
  /// (transfer prompt if the stockroom has some, or an "add anyway?" prompt
  /// if both are empty). When false, all stock warnings are suppressed and
  /// the sale proceeds silently (deducting from the stockroom when needed).
  final bool stockWarningsEnabled;

  /// App-internal manual clock. When [manualDateEnabled] is true the app treats
  /// [manualDate] (ticking forward) as "now" instead of the device clock.
  final bool manualDateEnabled;
  final DateTime? manualDate;

  final bool isLoading;

  const SettingsState({
    this.storeName = 'سوبر ماركت',
    this.storeAddress = '',
    this.storePhone = '',
    this.storeLogo = '',
    this.commercialRegistration = '',
    this.printerPort = '',
    this.labelPrinter = '',
    this.currency = 'EGP',
    this.printerConfigured = false,
    this.stockWarningsEnabled = true,
    this.manualDateEnabled = false,
    this.manualDate,
    this.isLoading = false,
  });

  SettingsState copyWith({
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? storeLogo,
    String? commercialRegistration,
    String? printerPort,
    String? labelPrinter,
    String? currency,
    bool? printerConfigured,
    bool? stockWarningsEnabled,
    bool? manualDateEnabled,
    DateTime? manualDate,
    bool? isLoading,
  }) {
    return SettingsState(
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storePhone: storePhone ?? this.storePhone,
      storeLogo: storeLogo ?? this.storeLogo,
      commercialRegistration:
          commercialRegistration ?? this.commercialRegistration,
      printerPort: printerPort ?? this.printerPort,
      labelPrinter: labelPrinter ?? this.labelPrinter,
      currency: currency ?? this.currency,
      printerConfigured: printerConfigured ?? this.printerConfigured,
      stockWarningsEnabled: stockWarningsEnabled ?? this.stockWarningsEnabled,
      manualDateEnabled: manualDateEnabled ?? this.manualDateEnabled,
      manualDate: manualDate ?? this.manualDate,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final AppDatabase _db;

  /// Fallback cache so hot reload doesn't lose the last printer port.
  static String _cachedPrinterPort = '';
  static String _cachedLabelPrinter = '';

  SettingsNotifier(this._db)
    : super(
        SettingsState(
          printerPort: _cachedPrinterPort,
          labelPrinter: _cachedLabelPrinter,
        ),
      ) {
    _load();
  }

  Future<void> _load() async {
    try {
      final allSettings = await _db.select(_db.appSettings).get();
      if (allSettings.isEmpty) return;
      final map = {for (final s in allSettings) s.key: s.value};
      _cachedPrinterPort = map['printer_port'] ?? _cachedPrinterPort;
      _cachedLabelPrinter = map['label_printer'] ?? _cachedLabelPrinter;

      // Manual clock: apply to TimeUtils so all date logic honors it.
      final manualEnabled = (map['manual_date_enabled'] ?? 'false') == 'true';
      final manualBase = int.tryParse(map['manual_date_value'] ?? '');
      final manualAnchor = int.tryParse(map['manual_date_anchor'] ?? '');
      DateTime? manualDate;
      if (manualEnabled && manualBase != null) {
        final base = DateTime.fromMillisecondsSinceEpoch(manualBase * 1000);
        final anchor = manualAnchor != null
            ? DateTime.fromMillisecondsSinceEpoch(manualAnchor * 1000)
            : DateTime.now();
        TimeUtils.setOverride(base, anchorReal: anchor);
        manualDate = base;
      } else {
        TimeUtils.setOverride(null);
      }

      state = SettingsState(
        storeName: map['store_name'] ?? 'سوبر ماركت',
        storeAddress: map['store_address'] ?? '',
        storePhone: map['store_phone'] ?? '',
        storeLogo: map['store_logo'] ?? '',
        commercialRegistration: map['commercial_registration'] ?? '',
        printerPort: _cachedPrinterPort,
        labelPrinter: _cachedLabelPrinter,
        currency: map['currency'] ?? 'EGP',
        printerConfigured:
            (map['printer_configured'] ?? 'false') == 'true' ||
            _cachedPrinterPort.isNotEmpty,
        stockWarningsEnabled:
            (map['stock_warnings_enabled'] ?? 'true') == 'true',
        manualDateEnabled: manualEnabled,
        manualDate: manualDate,
      );
    } catch (_) {
      // DB not ready yet — keep the cached/initial state
    }
  }

  /// Sets or clears the app-internal manual clock. When [value] is null the
  /// override is removed and the device clock is used again.
  Future<void> setManualDate(DateTime? value) async {
    try {
      if (value == null) {
        await _writeKey('manual_date_enabled', 'false');
        TimeUtils.setOverride(null);
      } else {
        final now = DateTime.now();
        await _writeKey('manual_date_enabled', 'true');
        await _writeKey(
          'manual_date_value',
          (value.millisecondsSinceEpoch ~/ 1000).toString(),
        );
        await _writeKey(
          'manual_date_anchor',
          (now.millisecondsSinceEpoch ~/ 1000).toString(),
        );
        TimeUtils.setOverride(value, anchorReal: now);
      }
    } catch (_) {}
    await _load();
  }

  Future<void> update(String key, String value) async {
    try {
      await _writeKey(key, value);
      // Flip the configured flag the first time a real printer is chosen.
      if (key == 'printer_port' && value.isNotEmpty) {
        await _writeKey('printer_configured', 'true');
      }
    } catch (_) {}
    await _load();
  }

  Future<void> _writeKey(String key, String value) async {
    final existing = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    if (existing == null) {
      await _db
          .into(_db.appSettings)
          .insert(AppSettingsCompanion.insert(key: key, value: value));
    } else {
      await (_db.update(_db.appSettings)..where((s) => s.key.equals(key)))
          .write(AppSettingsCompanion(value: Value(value)));
    }
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) {
    return SettingsNotifier(ref.watch(databaseProvider));
  },
);
