import 'dart:io';

import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/product_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/code_generator.dart';

/// Summary of an [ProductNotifier.importFromExcel] run.
class ExcelImportResult {
  final int inserted;
  final int updated;
  final int skipped;
  final List<String> errors;

  const ExcelImportResult({
    required this.inserted,
    required this.updated,
    required this.skipped,
    required this.errors,
  });
}

class ProductState {
  final List<Product> products;
  final List<Product> filteredProducts;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final String? typeFilter;

  const ProductState({
    this.products = const [],
    this.filteredProducts = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.typeFilter,
  });
}

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductDao _productDao;
  final CodeGenerator _codeGen;
  final AppDatabase _db;

  ProductNotifier(this._productDao, this._codeGen, this._db)
    : super(const ProductState()) {
    load();
  }

  Future<void> load() async {
    state = const ProductState(isLoading: true);
    try {
      final products = await _productDao.getAll();
      state = ProductState(
        products: products,
        filteredProducts: products,
        typeFilter: 'piece_gtin',
      );
      _applyFilters();
    } catch (e) {
      state = ProductState(error: 'فشل تحميل المنتجات: $e');
    }
  }

  void search(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilters();
  }

  void filterByType(String? type) {
    state = state.copyWith(typeFilter: type);
    _applyFilters();
  }

  void _applyFilters() {
    var filtered = state.products;
    if (state.searchQuery.trim().isNotEmpty) {
      final q = state.searchQuery.trim().toLowerCase();
      filtered = filtered
          .where(
            (p) =>
                p.nameAr.toLowerCase().contains(q) ||
                (p.nameEn ?? '').toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q),
          )
          .toList();
    }
    if (state.typeFilter != null) {
      filtered = filtered.where((p) => p.type == state.typeFilter).toList();
    }
    state = state.copyWith(filteredProducts: filtered);
  }

  /// Returns null if unique; an error string if [code] is already taken by
  /// another weight product (optionally excluding [excludeId] for edit).
  Future<String?> _checkScaleCodeUnique(String code, {int? excludeId}) async {
    final existing = await _productDao.getByScaleCode(code);
    if (existing == null) return null;
    if (excludeId != null && existing.id == excludeId) return null;
    return 'كود الميزان "$code" مستخدم بالفعل للمنتج: "${existing.nameAr}"';
  }

  Future<String?> addProduct({
    required String nameAr,
    String? nameEn,
    required String type,
    required int costPrice,
    required int sellPrice,
    int? lowStockThreshold,
    DateTime? expiryDate,
    int? initialUnits,
    double? initialWeightKg,
    int? piecesPerCarton,
    String? category,
    String? scaleCode,
    bool tracksInventory = true,
  }) async {
    try {
      String sku;
      if (type == 'piece_gtin') {
        return 'الرجاء مسح الباركود';
      }
      if (type == 'piece_internal') {
        sku = await _codeGen.generateInternalCode();
      } else {
        // Weight products: validate scaleCode first, then use it as the SKU.
        if (scaleCode == null || scaleCode.isEmpty) {
          return 'كود الميزان الإلكتروني مطلوب للمنتجات الوزنية';
        }
        final dupError = await _checkScaleCodeUnique(scaleCode);
        if (dupError != null) return dupError;
        sku = scaleCode; // Already normalized to 6 digits by the caller
      }

      final id = await _productDao.insert(
        ProductsCompanion.insert(
          sku: sku,
          nameAr: nameAr,
          type: type,
          costPrice: costPrice,
          sellPrice: sellPrice,
          nameEn: Value(nameEn),
          lowStockThreshold: Value(lowStockThreshold),
          expiryDate: Value(expiryDate),
          piecesPerCarton: Value(piecesPerCarton),
          category: Value(category),
          scaleCode: Value(type == 'weight' ? scaleCode : null),
          tracksInventory: Value(type == 'weight' ? tracksInventory : true),
        ),
      );

      final units = (initialUnits != null && initialUnits > 0)
          ? initialUnits
          : 0;
      final grams = (initialWeightKg != null && initialWeightKg > 0)
          ? (initialWeightKg * 1000).round()
          : 0;

      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: id,
              location: AppConstants.stockroomLocation,
              quantityUnits: Value(units),
              quantityGrams: Value(grams),
            ),
          );
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: id,
              location: AppConstants.supermarketLocation,
            ),
          );

      await load();
      return null;
    } catch (e) {
      return 'فشل إضافة المنتج: $e';
    }
  }

  Future<String?> addProductWithBarcode({
    required String sku,
    required String nameAr,
    String? nameEn,
    required int costPrice,
    required int sellPrice,
    int? lowStockThreshold,
    DateTime? expiryDate,
    int? initialUnits,
    int? piecesPerCarton,
    String? category,
  }) async {
    try {
      final existing = await _productDao.getBySku(sku);
      if (existing != null) return 'هذا الباركود موجود مسبقاً';

      final id = await _productDao.insert(
        ProductsCompanion.insert(
          sku: sku,
          nameAr: nameAr,
          type: 'piece_gtin',
          costPrice: costPrice,
          sellPrice: sellPrice,
          nameEn: Value(nameEn),
          lowStockThreshold: Value(lowStockThreshold),
          expiryDate: Value(expiryDate),
          piecesPerCarton: Value(piecesPerCarton),
          category: Value(category),
        ),
      );

      final units = (initialUnits != null && initialUnits > 0)
          ? initialUnits
          : 0;
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: id,
              location: AppConstants.stockroomLocation,
              quantityUnits: Value(units),
            ),
          );
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: id,
              location: AppConstants.supermarketLocation,
            ),
          );

      await load();
      return null;
    } catch (e) {
      return 'فشل إضافة المنتج: $e';
    }
  }

  Future<String?> updateProduct(
    int id, {
    required String nameAr,
    String? nameEn,
    required int costPrice,
    required int sellPrice,
    int oldSellPrice = 0,
    int? lowStockThreshold,
    DateTime? expiryDate,
    int? piecesPerCarton,
    String? category,
    int userId = 1,
    String? scaleCode,
    bool isWeightProduct = false,
    bool tracksInventory = true,
  }) async {
    try {
      if (isWeightProduct) {
        if (scaleCode == null || scaleCode.isEmpty) {
          return 'كود الميزان الإلكتروني مطلوب للمنتجات الوزنية';
        }
        final dupError = await _checkScaleCodeUnique(scaleCode, excludeId: id);
        if (dupError != null) return dupError;
      }

      await _productDao.update(
        ProductsCompanion(
          id: Value(id),
          nameAr: Value(nameAr),
          nameEn: Value(nameEn),
          costPrice: Value(costPrice),
          sellPrice: Value(sellPrice),
          lowStockThreshold: Value(lowStockThreshold),
          expiryDate: Value(expiryDate),
          piecesPerCarton: Value(piecesPerCarton),
          category: Value(category),
          scaleCode: isWeightProduct ? Value(scaleCode) : const Value.absent(),
          tracksInventory: isWeightProduct
              ? Value(tracksInventory)
              : const Value.absent(),
        ),
      );

      if (oldSellPrice != sellPrice) {
        await _db
            .into(_db.priceHistory)
            .insert(
              PriceHistoryCompanion.insert(
                productId: id,
                oldPrice: oldSellPrice,
                newPrice: sellPrice,
                changedBy: userId,
              ),
            );
      }

      await load();
      return null;
    } catch (e) {
      return 'فشل تحديث المنتج: $e';
    }
  }

  /// Lightweight update of just a product's cost & sell price (used by the
  /// quick price editor). Logs a price-history row when the sell price changes.
  Future<String?> updatePrices(
    int id, {
    required int costPrice,
    required int sellPrice,
    int oldSellPrice = 0,
    int userId = 1,
  }) async {
    try {
      await _productDao.update(
        ProductsCompanion(
          id: Value(id),
          costPrice: Value(costPrice),
          sellPrice: Value(sellPrice),
        ),
      );
      if (oldSellPrice != sellPrice) {
        await _db
            .into(_db.priceHistory)
            .insert(
              PriceHistoryCompanion.insert(
                productId: id,
                oldPrice: oldSellPrice,
                newPrice: sellPrice,
                changedBy: userId,
              ),
            );
      }
      await load();
      return null;
    } catch (e) {
      return 'فشل تحديث السعر: $e';
    }
  }

  Future<String?> deleteProduct(int id) async {
    try {
      await _productDao.delete(id);
      await load();
      return null;
    } catch (e) {
      return 'فشل حذف المنتج: $e';
    }
  }

  /// Imports/updates products from an .xlsx file. Each sheet maps to its own
  /// product type (matching the export layout):
  /// «المنتجات الجاهزة» → piece_gtin (matched by barcode),
  /// «المنتجات بدون باركود» → piece_internal (matched by internal code; a new
  /// code is generated when the column is empty),
  /// «منتجات الوزن» → weight (matched by scale code, quantity in kg).
  /// Any other sheet name (legacy single-sheet files) is treated as GTIN.
  /// Expected headers (order-independent, matched by Arabic label):
  /// الصنف, الاسم_بالإنجليزية, الباركود, المجموعة, سعر الشراء, سعر البيع, الكمية.
  Future<ExcelImportResult?> importFromExcel() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
    );
    if (result == null || result.files.isEmpty) return null;

    final file = File(result.files.single.path!);
    final bytes = file.readAsBytesSync();
    final excel = Excel.decodeBytes(bytes);

    var inserted = 0;
    var updated = 0;
    var skipped = 0;
    final errors = <String>[];

    String typeForSheet(String name) {
      final n = name.trim();
      if (n == 'منتجات الوزن') return 'weight';
      if (n == 'المنتجات بدون باركود') return 'piece_internal';
      return 'piece_gtin'; // «المنتجات الجاهزة» + legacy files
    }

    for (final tableName in excel.tables.keys) {
      final sheet = excel.tables[tableName]!;
      if (sheet.rows.isEmpty) continue;
      final type = typeForSheet(tableName);
      final isWeight = type == 'weight';

      final header = sheet.rows.first
          .map((c) => _cellText(c))
          .toList(growable: false);
      final nameCol = _findColumn(header, ['الصنف', 'اسم الصنف', 'الاسم']);
      final nameEnCol = _findColumn(header, [
        'الاسم_بالإنجليزية',
        'الاسم بالإنجليزية',
        'الاسم بالانجليزي',
      ]);
      final barcodeCol = _findColumn(header, [
        'الباركود',
        'باركود',
        'الكود',
        'كود الميزان',
      ]);
      final categoryCol = _findColumn(header, ['المجموعة', 'الفئة', 'التصنيف']);
      final costCol = _findColumn(header, ['سعر الشراء', 'سعر التكلفة']);
      final sellCol = _findColumn(header, ['سعر البيع']);
      final qtyCol = _findColumn(header, ['الكمية', 'الكمية المتاحة']);
      final thresholdCol = _findColumn(header, [
        'حد الطلب المنخفض',
        'حد الطلب',
      ]);
      final cartonCol = _findColumn(header, [
        'عدد القطع في الكرتونة',
        'القطع في الكرتونة',
        'الكرتونة',
      ]);
      final expiryCol = _findColumn(header, ['تاريخ الصلاحية', 'الصلاحية']);
      final tracksCol = _findColumn(header, ['له مخزون', 'يتتبع المخزون']);

      for (var i = 1; i < sheet.rows.length; i++) {
        final row = sheet.rows[i];
        String cellAt(int? col) =>
            (col == null || col >= row.length) ? '' : _cellText(row[col]);

        var code = cellAt(barcodeCol);
        final nameAr = cellAt(nameCol);
        // Name is always required. The code is required except for internal
        // (no-barcode) products, where a missing code means "generate one".
        if (nameAr.isEmpty || (code.isEmpty && type != 'piece_internal')) {
          skipped++;
          continue;
        }
        // Scale codes are stored zero-padded to 6 digits.
        if (isWeight) code = code.padLeft(6, '0');

        final nameEn = cellAt(nameEnCol);
        final category = cellAt(categoryCol);
        final costPrice = MoneyUtils.parse(cellAt(costCol));
        final sellPrice = MoneyUtils.parse(cellAt(sellCol));
        // Weight quantities are in kg (fractions allowed) → grams;
        // piece quantities are whole units.
        final qtyUnits = isWeight ? 0 : (int.tryParse(cellAt(qtyCol)) ?? 0);
        final qtyGrams = isWeight
            ? ((double.tryParse(cellAt(qtyCol)) ?? 0) * 1000).round()
            : 0;
        // Extended (form-parity) columns.
        final threshold = int.tryParse(cellAt(thresholdCol));
        final cartonPieces = int.tryParse(cellAt(cartonCol));
        final piecesPerCarton =
            (!isWeight && cartonPieces != null && cartonPieces >= 2)
            ? cartonPieces
            : null;
        final expiryDate = _parseDate(cellAt(expiryCol));
        // «له مخزون» — weight products only; anything except لا/no/false/0
        // (or empty) keeps tracking on.
        final tracksRaw = cellAt(tracksCol).trim().toLowerCase();
        final tracksInventory = !['لا', 'no', 'false', '0'].contains(tracksRaw);

        try {
          // Weight products match by scale code; others by sku.
          final existing = isWeight
              ? await _productDao.getByScaleCode(code)
              : (code.isEmpty ? null : await _productDao.getBySku(code));
          if (existing != null) {
            await _productDao.update(
              ProductsCompanion(
                id: Value(existing.id),
                nameAr: Value(nameAr),
                nameEn: Value(nameEn.isEmpty ? existing.nameEn : nameEn),
                category: Value(
                  category.isEmpty ? existing.category : category,
                ),
                costPrice: Value(costPrice),
                sellPrice: Value(sellPrice),
                lowStockThreshold: thresholdCol == null
                    ? const Value.absent()
                    : Value(threshold),
                piecesPerCarton: (isWeight || cartonCol == null)
                    ? const Value.absent()
                    : Value(piecesPerCarton),
                expiryDate: expiryCol == null
                    ? const Value.absent()
                    : Value(expiryDate),
                tracksInventory: (isWeight && tracksCol != null)
                    ? Value(tracksInventory)
                    : const Value.absent(),
              ),
            );
            await _setStockroomQuantity(existing.id, qtyUnits, grams: qtyGrams);
            updated++;
          } else {
            // Internal products without a code get a generated one.
            final sku = (type == 'piece_internal' && code.isEmpty)
                ? await _codeGen.generateInternalCode()
                : code;
            final id = await _productDao.insert(
              ProductsCompanion.insert(
                sku: sku,
                nameAr: nameAr,
                nameEn: Value(nameEn.isEmpty ? null : nameEn),
                type: type,
                costPrice: costPrice,
                sellPrice: sellPrice,
                category: Value(category.isEmpty ? null : category),
                scaleCode: Value(isWeight ? code : null),
                lowStockThreshold: Value(threshold),
                piecesPerCarton: Value(isWeight ? null : piecesPerCarton),
                expiryDate: Value(expiryDate),
                tracksInventory: Value(isWeight ? tracksInventory : true),
              ),
            );
            await _db
                .into(_db.stockBalances)
                .insert(
                  StockBalancesCompanion.insert(
                    productId: id,
                    location: AppConstants.stockroomLocation,
                    quantityUnits: Value(qtyUnits),
                    quantityGrams: Value(qtyGrams),
                  ),
                );
            await _db
                .into(_db.stockBalances)
                .insert(
                  StockBalancesCompanion.insert(
                    productId: id,
                    location: AppConstants.supermarketLocation,
                  ),
                );
            inserted++;
          }
        } catch (e) {
          errors.add('$nameAr ($code): $e');
        }
      }
    }

    await load();
    return ExcelImportResult(
      inserted: inserted,
      updated: updated,
      skipped: skipped,
      errors: errors,
    );
  }

  /// Exports all products to an .xlsx file split into three sheets by type:
  /// «المنتجات الجاهزة» (بباركود), «المنتجات بدون باركود», و«منتجات الوزن».
  /// Prompts for a save location. Returns: null if cancelled, a string starting
  /// with "فشل" on error, or the saved file path on success.
  Future<String?> exportToExcel() async {
    try {
      final products = await _productDao.getAll();
      final balances = await (_db.select(
        _db.stockBalances,
      )..where((b) => b.location.equals(AppConstants.stockroomLocation))).get();
      final srUnits = {for (final b in balances) b.productId: b.quantityUnits};
      final srGrams = {for (final b in balances) b.productId: b.quantityGrams};

      final excel = Excel.createExcel();
      final defaultName = excel.getDefaultSheet();

      // Piece sheets carry the carton column; the weight sheet carries the
      // inventory-tracking flag instead — mirroring the add-product form.
      void addPieceHeader(Sheet s) => s.appendRow([
        TextCellValue('الصنف'),
        TextCellValue('الاسم_بالإنجليزية'),
        TextCellValue('الباركود'),
        TextCellValue('المجموعة'),
        TextCellValue('سعر الشراء'),
        TextCellValue('سعر البيع'),
        TextCellValue('الكمية'),
        TextCellValue('حد الطلب المنخفض'),
        TextCellValue('عدد القطع في الكرتونة'),
        TextCellValue('تاريخ الصلاحية'),
      ]);
      void addWeightHeader(Sheet s) => s.appendRow([
        TextCellValue('الصنف'),
        TextCellValue('الاسم_بالإنجليزية'),
        TextCellValue('الباركود'),
        TextCellValue('المجموعة'),
        TextCellValue('سعر الشراء'),
        TextCellValue('سعر البيع'),
        TextCellValue('الكمية'),
        TextCellValue('له مخزون'),
        TextCellValue('تاريخ الصلاحية'),
      ]);

      String dateOf(DateTime? d) => d == null
          ? ''
          : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final gtinSheet = excel['المنتجات الجاهزة'];
      final internalSheet = excel['المنتجات بدون باركود'];
      final weightSheet = excel['منتجات الوزن'];
      addPieceHeader(gtinSheet);
      addPieceHeader(internalSheet);
      addWeightHeader(weightSheet);

      for (final p in products) {
        final isWeight = p.type == 'weight';
        // Weight → scale code + quantity in kg; pieces → sku + units.
        final CellValue qtyCell = isWeight
            ? DoubleCellValue((srGrams[p.id] ?? 0) / 1000)
            : IntCellValue(srUnits[p.id] ?? 0);
        final common = <CellValue>[
          TextCellValue(p.nameAr),
          TextCellValue(p.nameEn ?? ''),
          TextCellValue(isWeight ? (p.scaleCode ?? '') : p.sku),
          TextCellValue(p.category ?? ''),
          DoubleCellValue(p.costPrice / 100),
          DoubleCellValue(p.sellPrice / 100),
          qtyCell,
        ];
        if (isWeight) {
          weightSheet.appendRow([
            ...common,
            TextCellValue(p.tracksInventory ? 'نعم' : 'لا'),
            TextCellValue(dateOf(p.expiryDate)),
          ]);
        } else {
          final row = <CellValue>[
            ...common,
            p.lowStockThreshold == null
                ? TextCellValue('')
                : IntCellValue(p.lowStockThreshold!),
            p.piecesPerCarton == null
                ? TextCellValue('')
                : IntCellValue(p.piecesPerCarton!),
            TextCellValue(dateOf(p.expiryDate)),
          ];
          (p.type == 'piece_gtin' ? gtinSheet : internalSheet).appendRow(row);
        }
      }

      // Drop the auto-created empty default sheet.
      if (defaultName != null &&
          ![
            'المنتجات الجاهزة',
            'المنتجات بدون باركود',
            'منتجات الوزن',
          ].contains(defaultName)) {
        excel.delete(defaultName);
      }

      final bytes = excel.encode();
      if (bytes == null) return 'فشل إنشاء الملف';

      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ ملف المنتجات',
        fileName: 'المنتجات.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (path == null) return null; // cancelled

      final out = path.toLowerCase().endsWith('.xlsx') ? path : '$path.xlsx';
      File(out).writeAsBytesSync(bytes);
      return out;
    } catch (e) {
      return 'فشل التصدير: $e';
    }
  }

  /// Overwrites the stockroom AND supermarket balances for [productId] from
  /// the manual "edit quantity" fields. For piece products pass unit counts;
  /// for weight products pass grams. Only writes a location when its value
  /// actually changed, and logs a stocktake-adjustment movement for the delta.
  Future<void> setStockBalances(
    int productId, {
    required bool isWeight,
    required int stockroom,
    required int supermarket,
    int userId = 1,
  }) async {
    await _applyBalance(
      productId,
      AppConstants.stockroomLocation,
      isWeight,
      stockroom,
      userId,
    );
    await _applyBalance(
      productId,
      AppConstants.supermarketLocation,
      isWeight,
      supermarket,
      userId,
    );
    await load();
  }

  Future<void> _applyBalance(
    int productId,
    String location,
    bool isWeight,
    int value,
    int userId,
  ) async {
    final existing =
        await (_db.select(_db.stockBalances)..where(
              (b) =>
                  b.productId.equals(productId) & b.location.equals(location),
            ))
            .getSingleOrNull();
    final curUnits = existing?.quantityUnits ?? 0;
    final curGrams = existing?.quantityGrams ?? 0;
    final newUnits = isWeight ? curUnits : value;
    final newGrams = isWeight ? value : curGrams;
    if (newUnits == curUnits && newGrams == curGrams) return;

    if (existing == null) {
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: productId,
              location: location,
              quantityUnits: Value(newUnits),
              quantityGrams: Value(newGrams),
            ),
          );
    } else {
      await (_db.update(_db.stockBalances)..where(
            (b) => b.productId.equals(productId) & b.location.equals(location),
          ))
          .write(
            StockBalancesCompanion(
              quantityUnits: Value(newUnits),
              quantityGrams: Value(newGrams),
            ),
          );
    }

    await _db
        .into(_db.stockMovements)
        .insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: location,
            type: StockMovementType.stocktakeAdjust.name,
            qtyUnits: Value(newUnits - curUnits),
            qtyGrams: Value(newGrams - curGrams),
            createdBy: userId,
          ),
        );
  }

  /// Overwrites the stockroom balance for [productId] with [quantity] units
  /// (and optionally [grams] for weight products), inserting the balance row
  /// if it doesn't exist yet.
  Future<void> _setStockroomQuantity(
    int productId,
    int quantity, {
    int grams = 0,
  }) async {
    final row = StockBalancesCompanion(
      productId: Value(productId),
      location: const Value(AppConstants.stockroomLocation),
      quantityUnits: Value(quantity),
      quantityGrams: Value(grams),
    );
    final count =
        await (_db.update(_db.stockBalances)..where(
              (b) =>
                  b.productId.equals(productId) &
                  b.location.equals(AppConstants.stockroomLocation),
            ))
            .write(row);
    if (count == 0) {
      await _db
          .into(_db.stockBalances)
          .insertOnConflictUpdate(
            StockBalancesCompanion.insert(
              productId: productId,
              location: AppConstants.stockroomLocation,
              quantityUnits: Value(quantity),
              quantityGrams: Value(grams),
            ),
          );
    }
  }

  /// Parses an expiry-date cell. Accepts yyyy-mm-dd, yyyy/mm/dd, dd/mm/yyyy,
  /// and ISO datetime strings (what Excel date cells stringify to).
  DateTime? _parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final direct = DateTime.tryParse(s.replaceAll('/', '-'));
    if (direct != null) return direct;
    final m = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$').firstMatch(s);
    if (m != null) {
      return DateTime(
        int.parse(m.group(3)!),
        int.parse(m.group(2)!),
        int.parse(m.group(1)!),
      );
    }
    return null;
  }

  String _cellText(Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    var s = value.toString().trim();
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    return s;
  }

  int? _findColumn(List<String> header, List<String> candidates) {
    for (var i = 0; i < header.length; i++) {
      if (candidates.contains(header[i])) return i;
    }
    return null;
  }
}

extension on ProductState {
  ProductState copyWith({
    List<Product>? products,
    List<Product>? filteredProducts,
    bool? isLoading,
    String? error,
    String? searchQuery,
    String? typeFilter,
  }) {
    return ProductState(
      products: products ?? this.products,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      searchQuery: searchQuery ?? this.searchQuery,
      typeFilter: typeFilter ?? this.typeFilter,
    );
  }
}

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>((
  ref,
) {
  final dao = ref.watch(productDaoProvider);
  final codeGen = ref.watch(codeGeneratorProvider);
  final db = ref.watch(databaseProvider);
  return ProductNotifier(dao, codeGen, db);
});

/// Distinct, non-empty product categories — used to suggest existing
/// categories in the add/edit product forms.
final productCategoriesProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  final rows = await db.select(db.products).get();
  final set = <String>{};
  for (final p in rows) {
    final c = p.category?.trim();
    if (c != null && c.isNotEmpty) set.add(c);
  }
  final list = set.toList()..sort();
  return list;
});
