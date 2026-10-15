//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:api_client/src/model/sharing_preferences.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'contact_sharing_preferences.g.dart';

/// What the current user shares with one accepted contact.  `preferences` is the per-contact override when `is_override` is true, otherwise the user's global defaults (`GET /me/sharing-preferences`) — i.e. always the effective set for this contact.
///
/// Properties:
/// * [contactMatrixId] 
/// * [isOverride] 
/// * [preferences] 
@BuiltValue()
abstract class ContactSharingPreferences implements Built<ContactSharingPreferences, ContactSharingPreferencesBuilder> {
  @BuiltValueField(wireName: r'contact_matrix_id')
  String get contactMatrixId;

  @BuiltValueField(wireName: r'is_override')
  bool get isOverride;

  @BuiltValueField(wireName: r'preferences')
  SharingPreferences get preferences;

  ContactSharingPreferences._();

  factory ContactSharingPreferences([void updates(ContactSharingPreferencesBuilder b)]) = _$ContactSharingPreferences;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ContactSharingPreferencesBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ContactSharingPreferences> get serializer => _$ContactSharingPreferencesSerializer();
}

class _$ContactSharingPreferencesSerializer implements PrimitiveSerializer<ContactSharingPreferences> {
  @override
  final Iterable<Type> types = const [ContactSharingPreferences, _$ContactSharingPreferences];

  @override
  final String wireName = r'ContactSharingPreferences';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ContactSharingPreferences object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'contact_matrix_id';
    yield serializers.serialize(
      object.contactMatrixId,
      specifiedType: const FullType(String),
    );
    yield r'is_override';
    yield serializers.serialize(
      object.isOverride,
      specifiedType: const FullType(bool),
    );
    yield r'preferences';
    yield serializers.serialize(
      object.preferences,
      specifiedType: const FullType(SharingPreferences),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ContactSharingPreferences object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ContactSharingPreferencesBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'contact_matrix_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.contactMatrixId = valueDes;
          break;
        case r'is_override':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.isOverride = valueDes;
          break;
        case r'preferences':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SharingPreferences),
          ) as SharingPreferences;
          result.preferences.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ContactSharingPreferences deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ContactSharingPreferencesBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}

