// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_lookup.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CompanyLookup extends CompanyLookup {
  @override
  final String ico;
  @override
  final String name;
  @override
  final String? dataBoxId;

  factory _$CompanyLookup([void Function(CompanyLookupBuilder)? updates]) =>
      (CompanyLookupBuilder()..update(updates))._build();

  _$CompanyLookup._({required this.ico, required this.name, this.dataBoxId})
      : super._();
  @override
  CompanyLookup rebuild(void Function(CompanyLookupBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CompanyLookupBuilder toBuilder() => CompanyLookupBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CompanyLookup &&
        ico == other.ico &&
        name == other.name &&
        dataBoxId == other.dataBoxId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, ico.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, dataBoxId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CompanyLookup')
          ..add('ico', ico)
          ..add('name', name)
          ..add('dataBoxId', dataBoxId))
        .toString();
  }
}

class CompanyLookupBuilder
    implements Builder<CompanyLookup, CompanyLookupBuilder> {
  _$CompanyLookup? _$v;

  String? _ico;
  String? get ico => _$this._ico;
  set ico(String? ico) => _$this._ico = ico;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _dataBoxId;
  String? get dataBoxId => _$this._dataBoxId;
  set dataBoxId(String? dataBoxId) => _$this._dataBoxId = dataBoxId;

  CompanyLookupBuilder() {
    CompanyLookup._defaults(this);
  }

  CompanyLookupBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _ico = $v.ico;
      _name = $v.name;
      _dataBoxId = $v.dataBoxId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CompanyLookup other) {
    _$v = other as _$CompanyLookup;
  }

  @override
  void update(void Function(CompanyLookupBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CompanyLookup build() => _build();

  _$CompanyLookup _build() {
    final _$result = _$v ??
        _$CompanyLookup._(
          ico: BuiltValueNullFieldError.checkNotNull(
              ico, r'CompanyLookup', 'ico'),
          name: BuiltValueNullFieldError.checkNotNull(
              name, r'CompanyLookup', 'name'),
          dataBoxId: dataBoxId,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
