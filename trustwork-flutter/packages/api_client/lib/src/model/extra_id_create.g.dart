// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra_id_create.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExtraIdCreate extends ExtraIdCreate {
  @override
  final String label;
  @override
  final String? note;
  @override
  final String? pictureUrl;

  factory _$ExtraIdCreate([void Function(ExtraIdCreateBuilder)? updates]) =>
      (ExtraIdCreateBuilder()..update(updates))._build();

  _$ExtraIdCreate._({required this.label, this.note, this.pictureUrl})
      : super._();
  @override
  ExtraIdCreate rebuild(void Function(ExtraIdCreateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ExtraIdCreateBuilder toBuilder() => ExtraIdCreateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExtraIdCreate &&
        label == other.label &&
        note == other.note &&
        pictureUrl == other.pictureUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, label.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, pictureUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ExtraIdCreate')
          ..add('label', label)
          ..add('note', note)
          ..add('pictureUrl', pictureUrl))
        .toString();
  }
}

class ExtraIdCreateBuilder
    implements Builder<ExtraIdCreate, ExtraIdCreateBuilder> {
  _$ExtraIdCreate? _$v;

  String? _label;
  String? get label => _$this._label;
  set label(String? label) => _$this._label = label;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  String? _pictureUrl;
  String? get pictureUrl => _$this._pictureUrl;
  set pictureUrl(String? pictureUrl) => _$this._pictureUrl = pictureUrl;

  ExtraIdCreateBuilder() {
    ExtraIdCreate._defaults(this);
  }

  ExtraIdCreateBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _label = $v.label;
      _note = $v.note;
      _pictureUrl = $v.pictureUrl;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ExtraIdCreate other) {
    _$v = other as _$ExtraIdCreate;
  }

  @override
  void update(void Function(ExtraIdCreateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExtraIdCreate build() => _build();

  _$ExtraIdCreate _build() {
    final _$result = _$v ??
        _$ExtraIdCreate._(
          label: BuiltValueNullFieldError.checkNotNull(
              label, r'ExtraIdCreate', 'label'),
          note: note,
          pictureUrl: pictureUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
