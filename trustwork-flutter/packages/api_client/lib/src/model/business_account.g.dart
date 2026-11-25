// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_account.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BusinessAccount extends BusinessAccount {
  @override
  final int id;
  @override
  final String name;
  @override
  final String? description;
  @override
  final String? logoUrl;
  @override
  final String status;
  @override
  final String myRole;
  @override
  final String myStatus;
  @override
  final bool? isActive;
  @override
  final int? memberCount;
  @override
  final DateTime createdAt;
  @override
  final BusinessPendingChanges? pendingChanges;

  factory _$BusinessAccount([void Function(BusinessAccountBuilder)? updates]) =>
      (BusinessAccountBuilder()..update(updates))._build();

  _$BusinessAccount._(
      {required this.id,
      required this.name,
      this.description,
      this.logoUrl,
      required this.status,
      required this.myRole,
      required this.myStatus,
      this.isActive,
      this.memberCount,
      required this.createdAt,
      this.pendingChanges})
      : super._();
  @override
  BusinessAccount rebuild(void Function(BusinessAccountBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BusinessAccountBuilder toBuilder() => BusinessAccountBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BusinessAccount &&
        id == other.id &&
        name == other.name &&
        description == other.description &&
        logoUrl == other.logoUrl &&
        status == other.status &&
        myRole == other.myRole &&
        myStatus == other.myStatus &&
        isActive == other.isActive &&
        memberCount == other.memberCount &&
        createdAt == other.createdAt &&
        pendingChanges == other.pendingChanges;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, logoUrl.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, myRole.hashCode);
    _$hash = $jc(_$hash, myStatus.hashCode);
    _$hash = $jc(_$hash, isActive.hashCode);
    _$hash = $jc(_$hash, memberCount.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, pendingChanges.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BusinessAccount')
          ..add('id', id)
          ..add('name', name)
          ..add('description', description)
          ..add('logoUrl', logoUrl)
          ..add('status', status)
          ..add('myRole', myRole)
          ..add('myStatus', myStatus)
          ..add('isActive', isActive)
          ..add('memberCount', memberCount)
          ..add('createdAt', createdAt)
          ..add('pendingChanges', pendingChanges))
        .toString();
  }
}

class BusinessAccountBuilder
    implements Builder<BusinessAccount, BusinessAccountBuilder> {
  _$BusinessAccount? _$v;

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

  String? _status;
  String? get status => _$this._status;
  set status(String? status) => _$this._status = status;

  String? _myRole;
  String? get myRole => _$this._myRole;
  set myRole(String? myRole) => _$this._myRole = myRole;

  String? _myStatus;
  String? get myStatus => _$this._myStatus;
  set myStatus(String? myStatus) => _$this._myStatus = myStatus;

  bool? _isActive;
  bool? get isActive => _$this._isActive;
  set isActive(bool? isActive) => _$this._isActive = isActive;

  int? _memberCount;
  int? get memberCount => _$this._memberCount;
  set memberCount(int? memberCount) => _$this._memberCount = memberCount;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  BusinessPendingChangesBuilder? _pendingChanges;
  BusinessPendingChangesBuilder get pendingChanges =>
      _$this._pendingChanges ??= BusinessPendingChangesBuilder();
  set pendingChanges(BusinessPendingChangesBuilder? pendingChanges) =>
      _$this._pendingChanges = pendingChanges;

  BusinessAccountBuilder() {
    BusinessAccount._defaults(this);
  }

  BusinessAccountBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _description = $v.description;
      _logoUrl = $v.logoUrl;
      _status = $v.status;
      _myRole = $v.myRole;
      _myStatus = $v.myStatus;
      _isActive = $v.isActive;
      _memberCount = $v.memberCount;
      _createdAt = $v.createdAt;
      _pendingChanges = $v.pendingChanges?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BusinessAccount other) {
    _$v = other as _$BusinessAccount;
  }

  @override
  void update(void Function(BusinessAccountBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BusinessAccount build() => _build();

  _$BusinessAccount _build() {
    _$BusinessAccount _$result;
    try {
      _$result = _$v ??
          _$BusinessAccount._(
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'BusinessAccount', 'id'),
            name: BuiltValueNullFieldError.checkNotNull(
                name, r'BusinessAccount', 'name'),
            description: description,
            logoUrl: logoUrl,
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'BusinessAccount', 'status'),
            myRole: BuiltValueNullFieldError.checkNotNull(
                myRole, r'BusinessAccount', 'myRole'),
            myStatus: BuiltValueNullFieldError.checkNotNull(
                myStatus, r'BusinessAccount', 'myStatus'),
            isActive: isActive,
            memberCount: memberCount,
            createdAt: BuiltValueNullFieldError.checkNotNull(
                createdAt, r'BusinessAccount', 'createdAt'),
            pendingChanges: _pendingChanges?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'pendingChanges';
        _pendingChanges?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'BusinessAccount', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
