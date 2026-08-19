import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_failure.freezed.dart';

@freezed
sealed class AppFailure with _$AppFailure {
  const AppFailure._();

  const factory AppFailure.database(String message) = _DatabaseFailure;
  const factory AppFailure.notFound(String entity) = _NotFoundFailure;
  const factory AppFailure.validation(String message) = _ValidationFailure;
  const factory AppFailure.insufficientStock({
    required String productName,
    required String location,
  }) = _InsufficientStockFailure;
  const factory AppFailure.productExpired(String productName) =
      _ProductExpiredFailure;
  const factory AppFailure.shiftNotOpen() = _ShiftNotOpenFailure;
  const factory AppFailure.shiftAlreadyOpen() = _ShiftAlreadyOpenFailure;
  const factory AppFailure.invalidBarcode(String barcode) =
      _InvalidBarcodeFailure;
  const factory AppFailure.unauthorized(String message) = _UnauthorizedFailure;
  const factory AppFailure.export(String message) = _ExportFailure;
  const factory AppFailure.backup(String message) = _BackupFailure;
  const factory AppFailure.restore(String message) = _RestoreFailure;
  const factory AppFailure.unexpected(String message) = _UnexpectedFailure;

  String get userMessage => when(
    database: (message) => 'خطأ في قاعدة البيانات: $message',
    notFound: (entity) => '$entity غير موجود',
    validation: (message) => message,
    insufficientStock: (productName, location) =>
        'الكمية غير كافية من $productName في $location',
    productExpired: (productName) => '$productName منتهي الصلاحية',
    shiftNotOpen: () => 'لا يوجد وردية مفتوحة',
    shiftAlreadyOpen: () => 'توجد وردية مفتوحة بالفعل',
    invalidBarcode: (barcode) => 'باركود غير صالح: $barcode',
    unauthorized: (message) => message,
    export: (message) => 'خطأ في التصدير: $message',
    backup: (message) => 'خطأ في النسخ الاحتياطي: $message',
    restore: (message) => 'خطأ في الاستعادة: $message',
    unexpected: (message) => 'خطأ غير متوقع: $message',
  );
}

typedef Result<T> = (T?, AppFailure?);
typedef FutureResult<T> = Future<Result<T>>;
