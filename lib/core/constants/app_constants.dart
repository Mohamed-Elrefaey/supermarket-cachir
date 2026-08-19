class AppConstants {
  AppConstants._();

  static const String appName = 'MarketPOS';
  static const String appNameAr = 'سوبر ماركت';

  static const String currencyCode = 'EGP';
  static const String currencySymbol = 'ج.م';

  static const int weightBarcodePrefix = 100;
  static const int internalBarcodePrefix = 200;

  static const int expiryYellowDays = 30;
  static const int expiryRedDays = 7;

  /// Default "low stock" threshold (units) applied to piece products that have
  /// no explicit `lowStockThreshold` set — so the "منخفض" filter still works
  /// for imported/legacy products that were never given a threshold.
  static const int defaultLowStockThreshold = 10;

  static const String stockroomLocation = 'stockroom';
  static const String supermarketLocation = 'supermarket';

  static const String defaultOwnerPin = '1234';
  static const String defaultCashierPin = '1111';

  static const int dbVersion = 1;

  static const String dateFormat = 'yyyy-MM-dd';
  static const String dateTimeFormat = 'yyyy-MM-dd HH:mm:ss';
  static const String timeFormat = 'HH:mm:ss';
}

enum ProductType { pieceGtin, pieceInternal, weight }

enum StockMovementType {
  receiving,
  transferOut,
  transferIn,
  sale,
  returnSale,
  waste,
  damage,
  stocktakeAdjust,
}

enum DamageReason { broken, expired, manufacturingDefect, other }

enum PaymentMethod { cash, card }

enum ShiftStatus { open, closed }

enum UserRole { cashier, owner }

enum StocktakeStatus { draft, completed }

enum StocktakeLocation { stockroom, supermarket }
