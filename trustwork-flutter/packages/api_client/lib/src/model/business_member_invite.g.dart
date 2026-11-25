// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_member_invite.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessMemberInvite extends BusinessMemberInvite {
  @override
  final String matrixUserId;

  factory _$BusinessMemberInvite(
          [void Function(BusinessMemberInviteBuilder)? updates]) =>
      (BusinessMemberInviteBuilder()..update(updates))._build();

  _$BusinessMemberInvite._({required this.matrixUserId}) : super._();
  @override
  BusinessMemberInvite rebuild(
          void Function(BusinessMemberInviteBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessMemberInviteBuilder toBuilder() =>
      BusinessMemberInviteBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessMemberInvite && matrixUserId == other.matrixUserId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, matrixUserId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessMemberInvite')
          ..add('matrixUserId', matrixUserId))
        .toString();
  }
}

class BusinessMemberInviteBuilder
    implements Builder<BusinessMemberInvite, BusinessMemberInviteBuilder> {
  _$BusinessMemberInvite? _$v;

  String? _matrixUserId;
  String? get matrixUserId => _$this._matrixUserId;
  set matrixUserId(String? matrixUserId) => _$this._matrixUserId = matrixUserId;

  BusinessMemberInviteBuilder() {
    BusinessMemberInvite._defaults(this);
  }

  BusinessMemberInviteBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _matrixUserId = $v.matrixUserId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessMemberInvite other) {
    _$v = other as _$BusinessMemberInvite;
  }

  @override
  void update(void Function(BusinessMemberInviteBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessMemberInvite build() => _build();

  _$BusinessMemberInvite _build() {
    final _$result = _$v ??
        _$BusinessMemberInvite._(
          matrixUserId: BuiltValueNullFieldError.checkNotNull(
              matrixUserId, r'BusinessMemberInvite', 'matrixUserId'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
