import 'package:drift/drift.dart';

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sku => text().unique()();
  TextColumn get nameAr => text()();
  TextColumn get nameEn => text().nullable()();
  TextColumn get type => text()();

  /// 4-digit code pre-programmed into the electronic scale for a weight
  /// product (e.g. "0007"). The owner enters it manually to MATCH the scale —
  /// it is never auto-generated. NULL for piece products (they use GTIN or the
  /// "200" internal-code scheme on `sku` instead). Uniqueness among weight
  /// products is enforced both in app-validation and by a partial unique index.
  TextColumn get scaleCode => text().nullable()();
  IntColumn get costPrice => integer()();
  IntColumn get sellPrice => integer()();
  IntColumn get lowStockThreshold => integer().nullable()();

  /// Pieces per carton for piece products. NULL = no carton concept
  /// (display in pieces everywhere). Display/input convenience only —
  /// stock_balances always stores total pieces.
  IntColumn get piecesPerCarton => integer().nullable()();

  /// Optional user-defined category (e.g. أجبان، خضروات). NULL = uncategorized.
  TextColumn get category => text().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();

  /// Whether this weight product deducts from inventory on sale.
  /// true  = tracked (default — deducts grams from supermarket balance).
  /// false = untracked (sale record only, no stock movement written).
  /// For piece products this is always true and is not shown in the UI.
  BoolColumn get tracksInventory =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
