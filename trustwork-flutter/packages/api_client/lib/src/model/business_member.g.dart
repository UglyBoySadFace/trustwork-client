// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_member.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessMember extends BusinessMember {
  @override
  final String? matrixUserId;
  @override
  final String displayName;
  @override
  final String role;
  @override
  final String status;
  @override
  final DateTime invitedAt;
  @override
  final DateTime? joinedAt;

  factory _$BusinessMember([void Function(BusinessMemberBuilder)? updates]) =>
      (BusinessMemberBuilder()..update(updates))._build();

  _$BusinessMember._(
      {this.matrixUserId,
      required this.displayName,
      required this.role,
      required this.status,
      required this.invitedAt,
      this.joinedAt})
      : super._();
  @override
  BusinessMember rebuild(void Function(BusinessMemberBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessMemberBuilder toBuilder() => BusinessMemberBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessMember &&
        matrixUserId == other.matrixUserId &&
        displayName == other.displayName &&
        role == other.role &&
        status == other.status &&
        invitedAt == other.invitedAt &&
        joinedAt == other.joinedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, matrixUserId.hashCode);
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, invitedAt.hashCode);
    _$hash = $jc(_$hash, joinedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessMember')
          ..add('matrixUserId', matrixUserId)
          ..add('displayName', displayName)
          ..add('role', role)
          ..add('status', status)
          ..add('invitedAt', invitedAt)
          ..add('joinedAt', joinedAt))
        .toString();
  }
}

class BusinessMemberBuilder
    implements Builder<BusinessMember, BusinessMemberBuilder> {
  _$BusinessMember? _$v;

  String? _matrixUserId;
  String? get matrixUserId => _$this._matrixUserId;
  set matrixUserId(String? matrixUserId) => _$this._matrixUserId = matrixUserId;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  String? _role;
  String? get role => _$this._role;
  set role(String? role) => _$this._role = role;

  String? _status;
  String? get status => _$this._status;
  set status(String? status) => _$this._status = status;

  DateTime? _invitedAt;
  DateTime? get invitedAt => _$this._invitedAt;
  set invitedAt(DateTime? invitedAt) => _$this._invitedAt = invitedAt;

  DateTime? _joinedAt;
  DateTime? get joinedAt => _$this._joinedAt;
  set joinedAt(DateTime? joinedAt) => _$this._joinedAt = joinedAt;

  BusinessMemberBuilder() {
    BusinessMember._defaults(this);
  }

  BusinessMemberBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _matrixUserId = $v.matrixUserId;
      _displayName = $v.displayName;
      _role = $v.role;
      _status = $v.status;
      _invitedAt = $v.invitedAt;
      _joinedAt = $v.joinedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessMember other) {
    _$v = other as _$BusinessMember;
  }

  @override
  void update(void Function(BusinessMemberBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessMember build() => _build();

  _$BusinessMember _build() {
    final _$result = _$v ??
        _$BusinessMember._(
          matrixUserId: matrixUserId,
          displayName: BuiltValueNullFieldError.checkNotNull(
              displayName, r'BusinessMember', 'displayName'),
          role: BuiltValueNullFieldError.checkNotNull(
              role, r'BusinessMember', 'role'),
          status: BuiltValueNullFieldError.checkNotNull(
              status, r'BusinessMember', 'status'),
          invitedAt: BuiltValueNullFieldError.checkNotNull(
              invitedAt, r'BusinessMember', 'invitedAt'),
          joinedAt: joinedAt,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
