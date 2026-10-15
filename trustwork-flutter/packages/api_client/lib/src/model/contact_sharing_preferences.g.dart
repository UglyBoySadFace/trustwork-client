// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_sharing_preferences.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ContactSharingPreferences extends ContactSharingPreferences {
  @override
  final String contactMatrixId;
  @override
  final bool isOverride;
  @override
  final SharingPreferences preferences;

  factory _$ContactSharingPreferences(
          [void Function(ContactSharingPreferencesBuilder)? updates]) =>
      (ContactSharingPreferencesBuilder()..update(updates))._build();

  _$ContactSharingPreferences._(
      {required this.contactMatrixId,
      required this.isOverride,
      required this.preferences})
      : super._();
  @override
  ContactSharingPreferences rebuild(
          void Function(ContactSharingPreferencesBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ContactSharingPreferencesBuilder toBuilder() =>
      ContactSharingPreferencesBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ContactSharingPreferences &&
        contactMatrixId == other.contactMatrixId &&
        isOverride == other.isOverride &&
        preferences == other.preferences;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, contactMatrixId.hashCode);
    _$hash = $jc(_$hash, isOverride.hashCode);
    _$hash = $jc(_$hash, preferences.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ContactSharingPreferences')
          ..add('contactMatrixId', contactMatrixId)
          ..add('isOverride', isOverride)
          ..add('preferences', preferences))
        .toString();
  }
}

class ContactSharingPreferencesBuilder
    implements
        Builder<ContactSharingPreferences, ContactSharingPreferencesBuilder> {
  _$ContactSharingPreferences? _$v;

  String? _contactMatrixId;
  String? get contactMatrixId => _$this._contactMatrixId;
  set contactMatrixId(String? contactMatrixId) =>
      _$this._contactMatrixId = contactMatrixId;

  bool? _isOverride;
  bool? get isOverride => _$this._isOverride;
  set isOverride(bool? isOverride) => _$this._isOverride = isOverride;

  SharingPreferencesBuilder? _preferences;
  SharingPreferencesBuilder get preferences =>
      _$this._preferences ??= SharingPreferencesBuilder();
  set preferences(SharingPreferencesBuilder? preferences) =>
      _$this._preferences = preferences;

  ContactSharingPreferencesBuilder() {
    ContactSharingPreferences._defaults(this);
  }

  ContactSharingPreferencesBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _contactMatrixId = $v.contactMatrixId;
      _isOverride = $v.isOverride;
      _preferences = $v.preferences.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ContactSharingPreferences other) {
    _$v = other as _$ContactSharingPreferences;
  }

  @override
  void update(void Function(ContactSharingPreferencesBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ContactSharingPreferences build() => _build();

  _$ContactSharingPreferences _build() {
    _$ContactSharingPreferences _$result;
    try {
      _$result = _$v ??
          _$ContactSharingPreferences._(
            contactMatrixId: BuiltValueNullFieldError.checkNotNull(
                contactMatrixId,
                r'ContactSharingPreferences',
                'contactMatrixId'),
            isOverride: BuiltValueNullFieldError.checkNotNull(
                isOverride, r'ContactSharingPreferences', 'isOverride'),
            preferences: preferences.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'preferences';
        preferences.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ContactSharingPreferences', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
