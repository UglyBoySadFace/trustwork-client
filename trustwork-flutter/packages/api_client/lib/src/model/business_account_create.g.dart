// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_account_create.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessAccountCreate extends BusinessAccountCreate {
  @override
  final String ico;
  @override
  final String? description;
  @override
  final String? logoUrl;
  @override
  final bool? authorized;

  factory _$BusinessAccountCreate(
          [void Function(BusinessAccountCreateBuilder)? updates]) =>
      (BusinessAccountCreateBuilder()..update(updates))._build();

  _$BusinessAccountCreate._(
      {required this.ico, this.description, this.logoUrl, this.authorized})
      : super._();
  @override
  BusinessAccountCreate rebuild(
          void Function(BusinessAccountCreateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessAccountCreateBuilder toBuilder() =>
      BusinessAccountCreateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessAccountCreate &&
        ico == other.ico &&
        description == other.description &&
        logoUrl == other.logoUrl &&
        authorized == other.authorized;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, ico.hashCode);
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, logoUrl.hashCode);
    _$hash = $jc(_$hash, authorized.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessAccountCreate')
          ..add('ico', ico)
          ..add('description', description)
          ..add('logoUrl', logoUrl)
          ..add('authorized', authorized))
        .toString();
  }
}

class BusinessAccountCreateBuilder
    implements Builder<BusinessAccountCreate, BusinessAccountCreateBuilder> {
  _$BusinessAccountCreate? _$v;

  String? _ico;
  String? get ico => _$this._ico;
  set ico(String? ico) => _$this._ico = ico;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _logoUrl;
  String? get logoUrl => _$this._logoUrl;
  set logoUrl(String? logoUrl) => _$this._logoUrl = logoUrl;

  bool? _authorized;
  bool? get authorized => _$this._authorized;
  set authorized(bool? authorized) => _$this._authorized = authorized;

  BusinessAccountCreateBuilder() {
    BusinessAccountCreate._defaults(this);
  }

  BusinessAccountCreateBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _ico = $v.ico;
      _description = $v.description;
      _logoUrl = $v.logoUrl;
      _authorized = $v.authorized;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessAccountCreate other) {
    _$v = other as _$BusinessAccountCreate;
  }

  @override
  void update(void Function(BusinessAccountCreateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessAccountCreate build() => _build();

  _$BusinessAccountCreate _build() {
    final _$result = _$v ??
        _$BusinessAccountCreate._(
          ico: BuiltValueNullFieldError.checkNotNull(
              ico, r'BusinessAccountCreate', 'ico'),
          description: description,
          logoUrl: logoUrl,
          authorized: authorized,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
