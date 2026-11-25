// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_account_create.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessAccountCreate extends BusinessAccountCreate {
  @override
  final String name;
  @override
  final String? description;
  @override
  final String? logoUrl;

  factory _$BusinessAccountCreate(
          [void Function(BusinessAccountCreateBuilder)? updates]) =>
      (BusinessAccountCreateBuilder()..update(updates))._build();

  _$BusinessAccountCreate._(
      {required this.name, this.description, this.logoUrl})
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
        name == other.name &&
        description == other.description &&
        logoUrl == other.logoUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, logoUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessAccountCreate')
          ..add('name', name)
          ..add('description', description)
          ..add('logoUrl', logoUrl))
        .toString();
  }
}

class BusinessAccountCreateBuilder
    implements Builder<BusinessAccountCreate, BusinessAccountCreateBuilder> {
  _$BusinessAccountCreate? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _logoUrl;
  String? get logoUrl => _$this._logoUrl;
  set logoUrl(String? logoUrl) => _$this._logoUrl = logoUrl;

  BusinessAccountCreateBuilder() {
    BusinessAccountCreate._defaults(this);
  }

  BusinessAccountCreateBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _description = $v.description;
      _logoUrl = $v.logoUrl;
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
          name: BuiltValueNullFieldError.checkNotNull(
              name, r'BusinessAccountCreate', 'name'),
          description: description,
          logoUrl: logoUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
