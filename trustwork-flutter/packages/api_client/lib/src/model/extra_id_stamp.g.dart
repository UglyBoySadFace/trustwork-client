// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra_id_stamp.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExtraIdStamp extends ExtraIdStamp {
  @override
  final int number;
  @override
  final String extraId;
  @override
  final String label;
  @override
  final String? pictureUrl;

  factory _$ExtraIdStamp([void Function(ExtraIdStampBuilder)? updates]) =>
      (ExtraIdStampBuilder()..update(updates))._build();

  _$ExtraIdStamp._(
      {required this.number,
      required this.extraId,
      required this.label,
      this.pictureUrl})
      : super._();
  @override
  ExtraIdStamp rebuild(void Function(ExtraIdStampBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ExtraIdStampBuilder toBuilder() => ExtraIdStampBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExtraIdStamp &&
        number == other.number &&
        extraId == other.extraId &&
        label == other.label &&
        pictureUrl == other.pictureUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, number.hashCode);
    _$hash = $jc(_$hash, extraId.hashCode);
    _$hash = $jc(_$hash, label.hashCode);
    _$hash = $jc(_$hash, pictureUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ExtraIdStamp')
          ..add('number', number)
          ..add('extraId', extraId)
          ..add('label', label)
          ..add('pictureUrl', pictureUrl))
        .toString();
  }
}

class ExtraIdStampBuilder
    implements Builder<ExtraIdStamp, ExtraIdStampBuilder> {
  _$ExtraIdStamp? _$v;

  int? _number;
  int? get number => _$this._number;
  set number(int? number) => _$this._number = number;

  String? _extraId;
  String? get extraId => _$this._extraId;
  set extraId(String? extraId) => _$this._extraId = extraId;

  String? _label;
  String? get label => _$this._label;
  set label(String? label) => _$this._label = label;

  String? _pictureUrl;
  String? get pictureUrl => _$this._pictureUrl;
  set pictureUrl(String? pictureUrl) => _$this._pictureUrl = pictureUrl;

  ExtraIdStampBuilder() {
    ExtraIdStamp._defaults(this);
  }

  ExtraIdStampBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _number = $v.number;
      _extraId = $v.extraId;
      _label = $v.label;
      _pictureUrl = $v.pictureUrl;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ExtraIdStamp other) {
    _$v = other as _$ExtraIdStamp;
  }

  @override
  void update(void Function(ExtraIdStampBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExtraIdStamp build() => _build();

  _$ExtraIdStamp _build() {
    final _$result = _$v ??
        _$ExtraIdStamp._(
          number: BuiltValueNullFieldError.checkNotNull(
              number, r'ExtraIdStamp', 'number'),
          extraId: BuiltValueNullFieldError.checkNotNull(
              extraId, r'ExtraIdStamp', 'extraId'),
          label: BuiltValueNullFieldError.checkNotNull(
              label, r'ExtraIdStamp', 'label'),
          pictureUrl: pictureUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
