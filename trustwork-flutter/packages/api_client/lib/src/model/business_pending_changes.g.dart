// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_pending_changes.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessPendingChanges extends BusinessPendingChanges {
  @override
  final String name;
  @override
  final String? description;
  @override
  final String? logoUrl;

  factory _$BusinessPendingChanges(
          [void Function(BusinessPendingChangesBuilder)? updates]) =>
      (BusinessPendingChangesBuilder()..update(updates))._build();

  _$BusinessPendingChanges._(
      {required this.name, this.description, this.logoUrl})
      : super._();
  @override
  BusinessPendingChanges rebuild(
          void Function(BusinessPendingChangesBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessPendingChangesBuilder toBuilder() =>
      BusinessPendingChangesBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessPendingChanges &&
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
    return (newBuiltValueToStringHelper(r'BusinessPendingChanges')
          ..add('name', name)
          ..add('description', description)
          ..add('logoUrl', logoUrl))
        .toString();
  }
}

class BusinessPendingChangesBuilder
    implements Builder<BusinessPendingChanges, BusinessPendingChangesBuilder> {
  _$BusinessPendingChanges? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _logoUrl;
  String? get logoUrl => _$this._logoUrl;
  set logoUrl(String? logoUrl) => _$this._logoUrl = logoUrl;

  BusinessPendingChangesBuilder() {
    BusinessPendingChanges._defaults(this);
  }

  BusinessPendingChangesBuilder get _$this {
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
  void replace(BusinessPendingChanges other) {
    _$v = other as _$BusinessPendingChanges;
  }

  @override
  void update(void Function(BusinessPendingChangesBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessPendingChanges build() => _build();

  _$BusinessPendingChanges _build() {
    final _$result = _$v ??
        _$BusinessPendingChanges._(
          name: BuiltValueNullFieldError.checkNotNull(
              name, r'BusinessPendingChanges', 'name'),
          description: description,
          logoUrl: logoUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
