// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra_id.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExtraId extends ExtraId {
  @override
  final int id;
  @override
  final int number;
  @override
  final String extraId;
  @override
  final String label;
  @override
  final String? note;
  @override
  final String? pictureUrl;
  @override
  final DateTime createdAt;

  factory _$ExtraId([void Function(ExtraIdBuilder)? updates]) =>
      (ExtraIdBuilder()..update(updates))._build();

  _$ExtraId._(
      {required this.id,
      required this.number,
      required this.extraId,
      required this.label,
      this.note,
      this.pictureUrl,
      required this.createdAt})
      : super._();
  @override
  ExtraId rebuild(void Function(ExtraIdBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ExtraIdBuilder toBuilder() => ExtraIdBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExtraId &&
        id == other.id &&
        number == other.number &&
        extraId == other.extraId &&
        label == other.label &&
        note == other.note &&
        pictureUrl == other.pictureUrl &&
        createdAt == other.createdAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, number.hashCode);
    _$hash = $jc(_$hash, extraId.hashCode);
    _$hash = $jc(_$hash, label.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, pictureUrl.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ExtraId')
          ..add('id', id)
          ..add('number', number)
          ..add('extraId', extraId)
          ..add('label', label)
          ..add('note', note)
          ..add('pictureUrl', pictureUrl)
          ..add('createdAt', createdAt))
        .toString();
  }
}

class ExtraIdBuilder implements Builder<ExtraId, ExtraIdBuilder> {
  _$ExtraId? _$v;

  int? _id;
  int? get id => _$this._id;
  set id(int? id) => _$this._id = id;

  int? _number;
  int? get number => _$this._number;
  set number(int? number) => _$this._number = number;

  String? _extraId;
  String? get extraId => _$this._extraId;
  set extraId(String? extraId) => _$this._extraId = extraId;

  String? _label;
  String? get label => _$this._label;
  set label(String? label) => _$this._label = label;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  String? _pictureUrl;
  String? get pictureUrl => _$this._pictureUrl;
  set pictureUrl(String? pictureUrl) => _$this._pictureUrl = pictureUrl;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  ExtraIdBuilder() {
    ExtraId._defaults(this);
  }

  ExtraIdBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _number = $v.number;
      _extraId = $v.extraId;
      _label = $v.label;
      _note = $v.note;
      _pictureUrl = $v.pictureUrl;
      _createdAt = $v.createdAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ExtraId other) {
    _$v = other as _$ExtraId;
  }

  @override
  void update(void Function(ExtraIdBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExtraId build() => _build();

  _$ExtraId _build() {
    final _$result = _$v ??
        _$ExtraId._(
          id: BuiltValueNullFieldError.checkNotNull(id, r'ExtraId', 'id'),
          number: BuiltValueNullFieldError.checkNotNull(
              number, r'ExtraId', 'number'),
          extraId: BuiltValueNullFieldError.checkNotNull(
              extraId, r'ExtraId', 'extraId'),
          label:
              BuiltValueNullFieldError.checkNotNull(label, r'ExtraId', 'label'),
          note: note,
          pictureUrl: pictureUrl,
          createdAt: BuiltValueNullFieldError.checkNotNull(
              createdAt, r'ExtraId', 'createdAt'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
