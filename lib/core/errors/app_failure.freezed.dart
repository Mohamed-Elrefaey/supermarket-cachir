// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$AppFailure {
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AppFailureCopyWith<$Res> {
  factory $AppFailureCopyWith(
    AppFailure value,
    $Res Function(AppFailure) then,
  ) = _$AppFailureCopyWithImpl<$Res, AppFailure>;
}

/// @nodoc
class _$AppFailureCopyWithImpl<$Res, $Val extends AppFailure>
    implements $AppFailureCopyWith<$Res> {
  _$AppFailureCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
}

/// @nodoc
abstract class _$$DatabaseFailureImplCopyWith<$Res> {
  factory _$$DatabaseFailureImplCopyWith(
    _$DatabaseFailureImpl value,
    $Res Function(_$DatabaseFailureImpl) then,
  ) = __$$DatabaseFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$DatabaseFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$DatabaseFailureImpl>
    implements _$$DatabaseFailureImplCopyWith<$Res> {
  __$$DatabaseFailureImplCopyWithImpl(
    _$DatabaseFailureImpl _value,
    $Res Function(_$DatabaseFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$DatabaseFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$DatabaseFailureImpl extends _DatabaseFailure {
  const _$DatabaseFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.database(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DatabaseFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DatabaseFailureImplCopyWith<_$DatabaseFailureImpl> get copyWith =>
      __$$DatabaseFailureImplCopyWithImpl<_$DatabaseFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return database(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return database?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (database != null) {
      return database(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return database(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return database?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (database != null) {
      return database(this);
    }
    return orElse();
  }
}

abstract class _DatabaseFailure extends AppFailure {
  const factory _DatabaseFailure(final String message) = _$DatabaseFailureImpl;
  const _DatabaseFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DatabaseFailureImplCopyWith<_$DatabaseFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$NotFoundFailureImplCopyWith<$Res> {
  factory _$$NotFoundFailureImplCopyWith(
    _$NotFoundFailureImpl value,
    $Res Function(_$NotFoundFailureImpl) then,
  ) = __$$NotFoundFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String entity});
}

/// @nodoc
class __$$NotFoundFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$NotFoundFailureImpl>
    implements _$$NotFoundFailureImplCopyWith<$Res> {
  __$$NotFoundFailureImplCopyWithImpl(
    _$NotFoundFailureImpl _value,
    $Res Function(_$NotFoundFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? entity = null}) {
    return _then(
      _$NotFoundFailureImpl(
        null == entity
            ? _value.entity
            : entity // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$NotFoundFailureImpl extends _NotFoundFailure {
  const _$NotFoundFailureImpl(this.entity) : super._();

  @override
  final String entity;

  @override
  String toString() {
    return 'AppFailure.notFound(entity: $entity)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NotFoundFailureImpl &&
            (identical(other.entity, entity) || other.entity == entity));
  }

  @override
  int get hashCode => Object.hash(runtimeType, entity);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NotFoundFailureImplCopyWith<_$NotFoundFailureImpl> get copyWith =>
      __$$NotFoundFailureImplCopyWithImpl<_$NotFoundFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return notFound(entity);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return notFound?.call(entity);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (notFound != null) {
      return notFound(entity);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return notFound(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return notFound?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (notFound != null) {
      return notFound(this);
    }
    return orElse();
  }
}

abstract class _NotFoundFailure extends AppFailure {
  const factory _NotFoundFailure(final String entity) = _$NotFoundFailureImpl;
  const _NotFoundFailure._() : super._();

  String get entity;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NotFoundFailureImplCopyWith<_$NotFoundFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$ValidationFailureImplCopyWith<$Res> {
  factory _$$ValidationFailureImplCopyWith(
    _$ValidationFailureImpl value,
    $Res Function(_$ValidationFailureImpl) then,
  ) = __$$ValidationFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$ValidationFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$ValidationFailureImpl>
    implements _$$ValidationFailureImplCopyWith<$Res> {
  __$$ValidationFailureImplCopyWithImpl(
    _$ValidationFailureImpl _value,
    $Res Function(_$ValidationFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$ValidationFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$ValidationFailureImpl extends _ValidationFailure {
  const _$ValidationFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.validation(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ValidationFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ValidationFailureImplCopyWith<_$ValidationFailureImpl> get copyWith =>
      __$$ValidationFailureImplCopyWithImpl<_$ValidationFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return validation(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return validation?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (validation != null) {
      return validation(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return validation(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return validation?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (validation != null) {
      return validation(this);
    }
    return orElse();
  }
}

abstract class _ValidationFailure extends AppFailure {
  const factory _ValidationFailure(final String message) =
      _$ValidationFailureImpl;
  const _ValidationFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ValidationFailureImplCopyWith<_$ValidationFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$InsufficientStockFailureImplCopyWith<$Res> {
  factory _$$InsufficientStockFailureImplCopyWith(
    _$InsufficientStockFailureImpl value,
    $Res Function(_$InsufficientStockFailureImpl) then,
  ) = __$$InsufficientStockFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String productName, String location});
}

/// @nodoc
class __$$InsufficientStockFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$InsufficientStockFailureImpl>
    implements _$$InsufficientStockFailureImplCopyWith<$Res> {
  __$$InsufficientStockFailureImplCopyWithImpl(
    _$InsufficientStockFailureImpl _value,
    $Res Function(_$InsufficientStockFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? productName = null, Object? location = null}) {
    return _then(
      _$InsufficientStockFailureImpl(
        productName: null == productName
            ? _value.productName
            : productName // ignore: cast_nullable_to_non_nullable
                  as String,
        location: null == location
            ? _value.location
            : location // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$InsufficientStockFailureImpl extends _InsufficientStockFailure {
  const _$InsufficientStockFailureImpl({
    required this.productName,
    required this.location,
  }) : super._();

  @override
  final String productName;
  @override
  final String location;

  @override
  String toString() {
    return 'AppFailure.insufficientStock(productName: $productName, location: $location)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$InsufficientStockFailureImpl &&
            (identical(other.productName, productName) ||
                other.productName == productName) &&
            (identical(other.location, location) ||
                other.location == location));
  }

  @override
  int get hashCode => Object.hash(runtimeType, productName, location);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$InsufficientStockFailureImplCopyWith<_$InsufficientStockFailureImpl>
  get copyWith =>
      __$$InsufficientStockFailureImplCopyWithImpl<
        _$InsufficientStockFailureImpl
      >(this, _$identity);

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return insufficientStock(productName, location);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return insufficientStock?.call(productName, location);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (insufficientStock != null) {
      return insufficientStock(productName, location);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return insufficientStock(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return insufficientStock?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (insufficientStock != null) {
      return insufficientStock(this);
    }
    return orElse();
  }
}

abstract class _InsufficientStockFailure extends AppFailure {
  const factory _InsufficientStockFailure({
    required final String productName,
    required final String location,
  }) = _$InsufficientStockFailureImpl;
  const _InsufficientStockFailure._() : super._();

  String get productName;
  String get location;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$InsufficientStockFailureImplCopyWith<_$InsufficientStockFailureImpl>
  get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$ProductExpiredFailureImplCopyWith<$Res> {
  factory _$$ProductExpiredFailureImplCopyWith(
    _$ProductExpiredFailureImpl value,
    $Res Function(_$ProductExpiredFailureImpl) then,
  ) = __$$ProductExpiredFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String productName});
}

/// @nodoc
class __$$ProductExpiredFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$ProductExpiredFailureImpl>
    implements _$$ProductExpiredFailureImplCopyWith<$Res> {
  __$$ProductExpiredFailureImplCopyWithImpl(
    _$ProductExpiredFailureImpl _value,
    $Res Function(_$ProductExpiredFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? productName = null}) {
    return _then(
      _$ProductExpiredFailureImpl(
        null == productName
            ? _value.productName
            : productName // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$ProductExpiredFailureImpl extends _ProductExpiredFailure {
  const _$ProductExpiredFailureImpl(this.productName) : super._();

  @override
  final String productName;

  @override
  String toString() {
    return 'AppFailure.productExpired(productName: $productName)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ProductExpiredFailureImpl &&
            (identical(other.productName, productName) ||
                other.productName == productName));
  }

  @override
  int get hashCode => Object.hash(runtimeType, productName);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ProductExpiredFailureImplCopyWith<_$ProductExpiredFailureImpl>
  get copyWith =>
      __$$ProductExpiredFailureImplCopyWithImpl<_$ProductExpiredFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return productExpired(productName);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return productExpired?.call(productName);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (productExpired != null) {
      return productExpired(productName);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return productExpired(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return productExpired?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (productExpired != null) {
      return productExpired(this);
    }
    return orElse();
  }
}

abstract class _ProductExpiredFailure extends AppFailure {
  const factory _ProductExpiredFailure(final String productName) =
      _$ProductExpiredFailureImpl;
  const _ProductExpiredFailure._() : super._();

  String get productName;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ProductExpiredFailureImplCopyWith<_$ProductExpiredFailureImpl>
  get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$ShiftNotOpenFailureImplCopyWith<$Res> {
  factory _$$ShiftNotOpenFailureImplCopyWith(
    _$ShiftNotOpenFailureImpl value,
    $Res Function(_$ShiftNotOpenFailureImpl) then,
  ) = __$$ShiftNotOpenFailureImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$ShiftNotOpenFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$ShiftNotOpenFailureImpl>
    implements _$$ShiftNotOpenFailureImplCopyWith<$Res> {
  __$$ShiftNotOpenFailureImplCopyWithImpl(
    _$ShiftNotOpenFailureImpl _value,
    $Res Function(_$ShiftNotOpenFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
}

/// @nodoc

class _$ShiftNotOpenFailureImpl extends _ShiftNotOpenFailure {
  const _$ShiftNotOpenFailureImpl() : super._();

  @override
  String toString() {
    return 'AppFailure.shiftNotOpen()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ShiftNotOpenFailureImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return shiftNotOpen();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return shiftNotOpen?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (shiftNotOpen != null) {
      return shiftNotOpen();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return shiftNotOpen(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return shiftNotOpen?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (shiftNotOpen != null) {
      return shiftNotOpen(this);
    }
    return orElse();
  }
}

abstract class _ShiftNotOpenFailure extends AppFailure {
  const factory _ShiftNotOpenFailure() = _$ShiftNotOpenFailureImpl;
  const _ShiftNotOpenFailure._() : super._();
}

/// @nodoc
abstract class _$$ShiftAlreadyOpenFailureImplCopyWith<$Res> {
  factory _$$ShiftAlreadyOpenFailureImplCopyWith(
    _$ShiftAlreadyOpenFailureImpl value,
    $Res Function(_$ShiftAlreadyOpenFailureImpl) then,
  ) = __$$ShiftAlreadyOpenFailureImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$ShiftAlreadyOpenFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$ShiftAlreadyOpenFailureImpl>
    implements _$$ShiftAlreadyOpenFailureImplCopyWith<$Res> {
  __$$ShiftAlreadyOpenFailureImplCopyWithImpl(
    _$ShiftAlreadyOpenFailureImpl _value,
    $Res Function(_$ShiftAlreadyOpenFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
}

/// @nodoc

class _$ShiftAlreadyOpenFailureImpl extends _ShiftAlreadyOpenFailure {
  const _$ShiftAlreadyOpenFailureImpl() : super._();

  @override
  String toString() {
    return 'AppFailure.shiftAlreadyOpen()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ShiftAlreadyOpenFailureImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return shiftAlreadyOpen();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return shiftAlreadyOpen?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (shiftAlreadyOpen != null) {
      return shiftAlreadyOpen();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return shiftAlreadyOpen(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return shiftAlreadyOpen?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (shiftAlreadyOpen != null) {
      return shiftAlreadyOpen(this);
    }
    return orElse();
  }
}

abstract class _ShiftAlreadyOpenFailure extends AppFailure {
  const factory _ShiftAlreadyOpenFailure() = _$ShiftAlreadyOpenFailureImpl;
  const _ShiftAlreadyOpenFailure._() : super._();
}

/// @nodoc
abstract class _$$InvalidBarcodeFailureImplCopyWith<$Res> {
  factory _$$InvalidBarcodeFailureImplCopyWith(
    _$InvalidBarcodeFailureImpl value,
    $Res Function(_$InvalidBarcodeFailureImpl) then,
  ) = __$$InvalidBarcodeFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String barcode});
}

/// @nodoc
class __$$InvalidBarcodeFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$InvalidBarcodeFailureImpl>
    implements _$$InvalidBarcodeFailureImplCopyWith<$Res> {
  __$$InvalidBarcodeFailureImplCopyWithImpl(
    _$InvalidBarcodeFailureImpl _value,
    $Res Function(_$InvalidBarcodeFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? barcode = null}) {
    return _then(
      _$InvalidBarcodeFailureImpl(
        null == barcode
            ? _value.barcode
            : barcode // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$InvalidBarcodeFailureImpl extends _InvalidBarcodeFailure {
  const _$InvalidBarcodeFailureImpl(this.barcode) : super._();

  @override
  final String barcode;

  @override
  String toString() {
    return 'AppFailure.invalidBarcode(barcode: $barcode)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$InvalidBarcodeFailureImpl &&
            (identical(other.barcode, barcode) || other.barcode == barcode));
  }

  @override
  int get hashCode => Object.hash(runtimeType, barcode);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$InvalidBarcodeFailureImplCopyWith<_$InvalidBarcodeFailureImpl>
  get copyWith =>
      __$$InvalidBarcodeFailureImplCopyWithImpl<_$InvalidBarcodeFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return invalidBarcode(barcode);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return invalidBarcode?.call(barcode);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (invalidBarcode != null) {
      return invalidBarcode(barcode);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return invalidBarcode(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return invalidBarcode?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (invalidBarcode != null) {
      return invalidBarcode(this);
    }
    return orElse();
  }
}

abstract class _InvalidBarcodeFailure extends AppFailure {
  const factory _InvalidBarcodeFailure(final String barcode) =
      _$InvalidBarcodeFailureImpl;
  const _InvalidBarcodeFailure._() : super._();

  String get barcode;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$InvalidBarcodeFailureImplCopyWith<_$InvalidBarcodeFailureImpl>
  get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$UnauthorizedFailureImplCopyWith<$Res> {
  factory _$$UnauthorizedFailureImplCopyWith(
    _$UnauthorizedFailureImpl value,
    $Res Function(_$UnauthorizedFailureImpl) then,
  ) = __$$UnauthorizedFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$UnauthorizedFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$UnauthorizedFailureImpl>
    implements _$$UnauthorizedFailureImplCopyWith<$Res> {
  __$$UnauthorizedFailureImplCopyWithImpl(
    _$UnauthorizedFailureImpl _value,
    $Res Function(_$UnauthorizedFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$UnauthorizedFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$UnauthorizedFailureImpl extends _UnauthorizedFailure {
  const _$UnauthorizedFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.unauthorized(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UnauthorizedFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UnauthorizedFailureImplCopyWith<_$UnauthorizedFailureImpl> get copyWith =>
      __$$UnauthorizedFailureImplCopyWithImpl<_$UnauthorizedFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return unauthorized(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return unauthorized?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (unauthorized != null) {
      return unauthorized(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return unauthorized(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return unauthorized?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (unauthorized != null) {
      return unauthorized(this);
    }
    return orElse();
  }
}

abstract class _UnauthorizedFailure extends AppFailure {
  const factory _UnauthorizedFailure(final String message) =
      _$UnauthorizedFailureImpl;
  const _UnauthorizedFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UnauthorizedFailureImplCopyWith<_$UnauthorizedFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$ExportFailureImplCopyWith<$Res> {
  factory _$$ExportFailureImplCopyWith(
    _$ExportFailureImpl value,
    $Res Function(_$ExportFailureImpl) then,
  ) = __$$ExportFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$ExportFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$ExportFailureImpl>
    implements _$$ExportFailureImplCopyWith<$Res> {
  __$$ExportFailureImplCopyWithImpl(
    _$ExportFailureImpl _value,
    $Res Function(_$ExportFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$ExportFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$ExportFailureImpl extends _ExportFailure {
  const _$ExportFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.export(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExportFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExportFailureImplCopyWith<_$ExportFailureImpl> get copyWith =>
      __$$ExportFailureImplCopyWithImpl<_$ExportFailureImpl>(this, _$identity);

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return export(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return export?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (export != null) {
      return export(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return export(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return export?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (export != null) {
      return export(this);
    }
    return orElse();
  }
}

abstract class _ExportFailure extends AppFailure {
  const factory _ExportFailure(final String message) = _$ExportFailureImpl;
  const _ExportFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExportFailureImplCopyWith<_$ExportFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$BackupFailureImplCopyWith<$Res> {
  factory _$$BackupFailureImplCopyWith(
    _$BackupFailureImpl value,
    $Res Function(_$BackupFailureImpl) then,
  ) = __$$BackupFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$BackupFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$BackupFailureImpl>
    implements _$$BackupFailureImplCopyWith<$Res> {
  __$$BackupFailureImplCopyWithImpl(
    _$BackupFailureImpl _value,
    $Res Function(_$BackupFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$BackupFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$BackupFailureImpl extends _BackupFailure {
  const _$BackupFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.backup(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BackupFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BackupFailureImplCopyWith<_$BackupFailureImpl> get copyWith =>
      __$$BackupFailureImplCopyWithImpl<_$BackupFailureImpl>(this, _$identity);

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return backup(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return backup?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (backup != null) {
      return backup(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return backup(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return backup?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (backup != null) {
      return backup(this);
    }
    return orElse();
  }
}

abstract class _BackupFailure extends AppFailure {
  const factory _BackupFailure(final String message) = _$BackupFailureImpl;
  const _BackupFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BackupFailureImplCopyWith<_$BackupFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$RestoreFailureImplCopyWith<$Res> {
  factory _$$RestoreFailureImplCopyWith(
    _$RestoreFailureImpl value,
    $Res Function(_$RestoreFailureImpl) then,
  ) = __$$RestoreFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$RestoreFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$RestoreFailureImpl>
    implements _$$RestoreFailureImplCopyWith<$Res> {
  __$$RestoreFailureImplCopyWithImpl(
    _$RestoreFailureImpl _value,
    $Res Function(_$RestoreFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$RestoreFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$RestoreFailureImpl extends _RestoreFailure {
  const _$RestoreFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.restore(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RestoreFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RestoreFailureImplCopyWith<_$RestoreFailureImpl> get copyWith =>
      __$$RestoreFailureImplCopyWithImpl<_$RestoreFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return restore(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return restore?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (restore != null) {
      return restore(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return restore(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return restore?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (restore != null) {
      return restore(this);
    }
    return orElse();
  }
}

abstract class _RestoreFailure extends AppFailure {
  const factory _RestoreFailure(final String message) = _$RestoreFailureImpl;
  const _RestoreFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RestoreFailureImplCopyWith<_$RestoreFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$UnexpectedFailureImplCopyWith<$Res> {
  factory _$$UnexpectedFailureImplCopyWith(
    _$UnexpectedFailureImpl value,
    $Res Function(_$UnexpectedFailureImpl) then,
  ) = __$$UnexpectedFailureImplCopyWithImpl<$Res>;
  @useResult
  $Res call({String message});
}

/// @nodoc
class __$$UnexpectedFailureImplCopyWithImpl<$Res>
    extends _$AppFailureCopyWithImpl<$Res, _$UnexpectedFailureImpl>
    implements _$$UnexpectedFailureImplCopyWith<$Res> {
  __$$UnexpectedFailureImplCopyWithImpl(
    _$UnexpectedFailureImpl _value,
    $Res Function(_$UnexpectedFailureImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? message = null}) {
    return _then(
      _$UnexpectedFailureImpl(
        null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$UnexpectedFailureImpl extends _UnexpectedFailure {
  const _$UnexpectedFailureImpl(this.message) : super._();

  @override
  final String message;

  @override
  String toString() {
    return 'AppFailure.unexpected(message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UnexpectedFailureImpl &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UnexpectedFailureImplCopyWith<_$UnexpectedFailureImpl> get copyWith =>
      __$$UnexpectedFailureImplCopyWithImpl<_$UnexpectedFailureImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String message) database,
    required TResult Function(String entity) notFound,
    required TResult Function(String message) validation,
    required TResult Function(String productName, String location)
    insufficientStock,
    required TResult Function(String productName) productExpired,
    required TResult Function() shiftNotOpen,
    required TResult Function() shiftAlreadyOpen,
    required TResult Function(String barcode) invalidBarcode,
    required TResult Function(String message) unauthorized,
    required TResult Function(String message) export,
    required TResult Function(String message) backup,
    required TResult Function(String message) restore,
    required TResult Function(String message) unexpected,
  }) {
    return unexpected(message);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message)? database,
    TResult? Function(String entity)? notFound,
    TResult? Function(String message)? validation,
    TResult? Function(String productName, String location)? insufficientStock,
    TResult? Function(String productName)? productExpired,
    TResult? Function()? shiftNotOpen,
    TResult? Function()? shiftAlreadyOpen,
    TResult? Function(String barcode)? invalidBarcode,
    TResult? Function(String message)? unauthorized,
    TResult? Function(String message)? export,
    TResult? Function(String message)? backup,
    TResult? Function(String message)? restore,
    TResult? Function(String message)? unexpected,
  }) {
    return unexpected?.call(message);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message)? database,
    TResult Function(String entity)? notFound,
    TResult Function(String message)? validation,
    TResult Function(String productName, String location)? insufficientStock,
    TResult Function(String productName)? productExpired,
    TResult Function()? shiftNotOpen,
    TResult Function()? shiftAlreadyOpen,
    TResult Function(String barcode)? invalidBarcode,
    TResult Function(String message)? unauthorized,
    TResult Function(String message)? export,
    TResult Function(String message)? backup,
    TResult Function(String message)? restore,
    TResult Function(String message)? unexpected,
    required TResult orElse(),
  }) {
    if (unexpected != null) {
      return unexpected(message);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_DatabaseFailure value) database,
    required TResult Function(_NotFoundFailure value) notFound,
    required TResult Function(_ValidationFailure value) validation,
    required TResult Function(_InsufficientStockFailure value)
    insufficientStock,
    required TResult Function(_ProductExpiredFailure value) productExpired,
    required TResult Function(_ShiftNotOpenFailure value) shiftNotOpen,
    required TResult Function(_ShiftAlreadyOpenFailure value) shiftAlreadyOpen,
    required TResult Function(_InvalidBarcodeFailure value) invalidBarcode,
    required TResult Function(_UnauthorizedFailure value) unauthorized,
    required TResult Function(_ExportFailure value) export,
    required TResult Function(_BackupFailure value) backup,
    required TResult Function(_RestoreFailure value) restore,
    required TResult Function(_UnexpectedFailure value) unexpected,
  }) {
    return unexpected(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_DatabaseFailure value)? database,
    TResult? Function(_NotFoundFailure value)? notFound,
    TResult? Function(_ValidationFailure value)? validation,
    TResult? Function(_InsufficientStockFailure value)? insufficientStock,
    TResult? Function(_ProductExpiredFailure value)? productExpired,
    TResult? Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult? Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult? Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult? Function(_UnauthorizedFailure value)? unauthorized,
    TResult? Function(_ExportFailure value)? export,
    TResult? Function(_BackupFailure value)? backup,
    TResult? Function(_RestoreFailure value)? restore,
    TResult? Function(_UnexpectedFailure value)? unexpected,
  }) {
    return unexpected?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_DatabaseFailure value)? database,
    TResult Function(_NotFoundFailure value)? notFound,
    TResult Function(_ValidationFailure value)? validation,
    TResult Function(_InsufficientStockFailure value)? insufficientStock,
    TResult Function(_ProductExpiredFailure value)? productExpired,
    TResult Function(_ShiftNotOpenFailure value)? shiftNotOpen,
    TResult Function(_ShiftAlreadyOpenFailure value)? shiftAlreadyOpen,
    TResult Function(_InvalidBarcodeFailure value)? invalidBarcode,
    TResult Function(_UnauthorizedFailure value)? unauthorized,
    TResult Function(_ExportFailure value)? export,
    TResult Function(_BackupFailure value)? backup,
    TResult Function(_RestoreFailure value)? restore,
    TResult Function(_UnexpectedFailure value)? unexpected,
    required TResult orElse(),
  }) {
    if (unexpected != null) {
      return unexpected(this);
    }
    return orElse();
  }
}

abstract class _UnexpectedFailure extends AppFailure {
  const factory _UnexpectedFailure(final String message) =
      _$UnexpectedFailureImpl;
  const _UnexpectedFailure._() : super._();

  String get message;

  /// Create a copy of AppFailure
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UnexpectedFailureImplCopyWith<_$UnexpectedFailureImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
