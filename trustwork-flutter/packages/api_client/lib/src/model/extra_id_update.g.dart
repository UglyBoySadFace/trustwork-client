// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra_id_update.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExtraIdUpdate extends ExtraIdUpdate {
  @override
  final String? label;
  @override
  final String? note;
  @override
  final String? pictureUrl;

  factory _$ExtraIdUpdate([void Function(ExtraIdUpdateBuilder)? updates]) =>
      (ExtraIdUpdateBuilder()..update(updates))._build();

  _$ExtraIdUpdate._({this.label, this.note, this.pictureUrl}) : super._();
  @override
  ExtraIdUpdate rebuild(void Function(ExtraIdUpdateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ExtraIdUpdateBuilder toBuilder() => ExtraIdUpdateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExtraIdUpdate &&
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
    return (newBuiltValueToStringHelper(r'ExtraIdUpdate')
          ..add('label', label)
          ..add('note', note)
          ..add('pictureUrl', pictureUrl))
        .toString();
  }
}

class ExtraIdUpdateBuilder
    implements Builder<ExtraIdUpdate, ExtraIdUpdateBuilder> {
  _$ExtraIdUpdate? _$v;

  String? _label;
  String? get label => _$this._label;
  set label(String? label) => _$this._label = label;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  String? _pictureUrl;
  String? get pictureUrl => _$this._pictureUrl;
  set pictureUrl(String? pictureUrl) => _$this._pictureUrl = pictureUrl;

  ExtraIdUpdateBuilder() {
    ExtraIdUpdate._defaults(this);
  }

  ExtraIdUpdateBuilder get _$this {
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
  void replace(ExtraIdUpdate other) {
    _$v = other as _$ExtraIdUpdate;
  }

  @override
  void update(void Function(ExtraIdUpdateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExtraIdUpdate build() => _build();

  _$ExtraIdUpdate _build() {
    final _$result = _$v ??
        _$ExtraIdUpdate._(
          label: label,
          note: note,
          pictureUrl: pictureUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
