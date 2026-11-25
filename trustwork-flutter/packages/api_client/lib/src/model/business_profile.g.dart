// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_profile.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessProfile extends BusinessProfile {
  @override
  final int id;
  @override
  final String name;
  @override
  final String? description;
  @override
  final String? logoUrl;

  factory _$BusinessProfile([void Function(BusinessProfileBuilder)? updates]) =>
      (BusinessProfileBuilder()..update(updates))._build();

  _$BusinessProfile._(
      {required this.id, required this.name, this.description, this.logoUrl})
      : super._();
  @override
  BusinessProfile rebuild(void Function(BusinessProfileBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessProfileBuilder toBuilder() => BusinessProfileBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessProfile &&
        id == other.id &&
        name == other.name &&
        description == other.description &&
        logoUrl == other.logoUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, logoUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessProfile')
          ..add('id', id)
          ..add('name', name)
          ..add('description', description)
          ..add('logoUrl', logoUrl))
        .toString();
  }
}

class BusinessProfileBuilder
    implements Builder<BusinessProfile, BusinessProfileBuilder> {
  _$BusinessProfile? _$v;

  int? _id;
  int? get id => _$this._id;
  set id(int? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _logoUrl;
  String? get logoUrl => _$this._logoUrl;
  set logoUrl(String? logoUrl) => _$this._logoUrl = logoUrl;

  BusinessProfileBuilder() {
    BusinessProfile._defaults(this);
  }

  BusinessProfileBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _description = $v.description;
      _logoUrl = $v.logoUrl;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessProfile other) {
    _$v = other as _$BusinessProfile;
  }

  @override
  void update(void Function(BusinessProfileBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessProfile build() => _build();

  _$BusinessProfile _build() {
    final _$result = _$v ??
        _$BusinessProfile._(
          id: BuiltValueNullFieldError.checkNotNull(
              id, r'BusinessProfile', 'id'),
          name: BuiltValueNullFieldError.checkNotNull(
              name, r'BusinessProfile', 'name'),
          description: description,
          logoUrl: logoUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
