// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_verify_code.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessVerifyCode extends BusinessVerifyCode {
  @override
  final String code;

  factory _$BusinessVerifyCode(
          [void Function(BusinessVerifyCodeBuilder)? updates]) =>
      (BusinessVerifyCodeBuilder()..update(updates))._build();

  _$BusinessVerifyCode._({required this.code}) : super._();
  @override
  BusinessVerifyCode rebuild(
          void Function(BusinessVerifyCodeBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessVerifyCodeBuilder toBuilder() =>
      BusinessVerifyCodeBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessVerifyCode && code == other.code;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, code.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessVerifyCode')
          ..add('code', code))
        .toString();
  }
}

class BusinessVerifyCodeBuilder
    implements Builder<BusinessVerifyCode, BusinessVerifyCodeBuilder> {
  _$BusinessVerifyCode? _$v;

  String? _code;
  String? get code => _$this._code;
  set code(String? code) => _$this._code = code;

  BusinessVerifyCodeBuilder() {
    BusinessVerifyCode._defaults(this);
  }

  BusinessVerifyCodeBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _code = $v.code;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessVerifyCode other) {
    _$v = other as _$BusinessVerifyCode;
  }

  @override
  void update(void Function(BusinessVerifyCodeBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessVerifyCode build() => _build();

  _$BusinessVerifyCode _build() {
    final _$result = _$v ??
        _$BusinessVerifyCode._(
          code: BuiltValueNullFieldError.checkNotNull(
              code, r'BusinessVerifyCode', 'code'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
