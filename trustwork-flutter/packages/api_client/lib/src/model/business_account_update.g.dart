// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_account_update.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessAccountUpdate extends BusinessAccountUpdate {
  @override
  final String? name;
  @override
  final String? description;
  @override
  final String? logoUrl;

  factory _$BusinessAccountUpdate(
          [void Function(BusinessAccountUpdateBuilder)? updates]) =>
      (BusinessAccountUpdateBuilder()..update(updates))._build();

  _$BusinessAccountUpdate._({this.name, this.description, this.logoUrl})
      : super._();
  @override
  BusinessAccountUpdate rebuild(
          void Function(BusinessAccountUpdateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessAccountUpdateBuilder toBuilder() =>
      BusinessAccountUpdateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessAccountUpdate &&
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
    return (newBuiltValueToStringHelper(r'BusinessAccountUpdate')
          ..add('name', name)
          ..add('description', description)
          ..add('logoUrl', logoUrl))
        .toString();
  }
}

class BusinessAccountUpdateBuilder
    implements Builder<BusinessAccountUpdate, BusinessAccountUpdateBuilder> {
  _$BusinessAccountUpdate? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _logoUrl;
  String? get logoUrl => _$this._logoUrl;
  set logoUrl(String? logoUrl) => _$this._logoUrl = logoUrl;

  BusinessAccountUpdateBuilder() {
    BusinessAccountUpdate._defaults(this);
  }

  BusinessAccountUpdateBuilder get _$this {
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
  void replace(BusinessAccountUpdate other) {
    _$v = other as _$BusinessAccountUpdate;
  }

  @override
  void update(void Function(BusinessAccountUpdateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessAccountUpdate build() => _build();

  _$BusinessAccountUpdate _build() {
    final _$result = _$v ??
        _$BusinessAccountUpdate._(
          name: name,
          description: description,
          logoUrl: logoUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
