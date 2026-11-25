//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'business_member.g.dart';

/// A member (or pending invitee) of a business account, as its admin sees them.  `display_name` is empty for a pending invitee the admin does not already know — the invitee has not disclosed their identity until they join.
///
/// Properties:
/// * [matrixUserId] 
/// * [displayName] 
/// * [role] 
/// * [status] 
/// * [invitedAt] 
/// * [joinedAt] 
@BuiltValue()
abstract class BusinessMember implements Built<BusinessMember, BusinessMemberBuilder> {
  @BuiltValueField(wireName: r'matrix_user_id')
  String? get matrixUserId;

  @BuiltValueField(wireName: r'display_name')
  String get displayName;

  @BuiltValueField(wireName: r'role')
  String get role;

  @BuiltValueField(wireName: r'status')
  String get status;

  @BuiltValueField(wireName: r'invited_at')
  DateTime get invitedAt;

  @BuiltValueField(wireName: r'joined_at')
  DateTime? get joinedAt;

  BusinessMember._();

  factory BusinessMember([void updates(BusinessMemberBuilder b)]) = _$BusinessMember;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BusinessMemberBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<BusinessMember> get serializer => _$BusinessMemberSerializer();
}

class _$BusinessMemberSerializer implements PrimitiveSerializer<BusinessMember> {
  @override
  final Iterable<Type> types = const [BusinessMember, _$BusinessMember];

  @override
  final String wireName = r'BusinessMember';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BusinessMember object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.matrixUserId != null) {
      yield r'matrix_user_id';
      yield serializers.serialize(
        object.matrixUserId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'display_name';
    yield serializers.serialize(
      object.displayName,
      specifiedType: const FullType(String),
    );
    yield r'role';
    yield serializers.serialize(
      object.role,
      specifiedType: const FullType(String),
    );
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(String),
    );
    yield r'invited_at';
    yield serializers.serialize(
      object.invitedAt,
      specifiedType: const FullType(DateTime),
    );
    if (object.joinedAt != null) {
      yield r'joined_at';
      yield serializers.serialize(
        object.joinedAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    BusinessMember object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required BusinessMemberBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'matrix_user_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.matrixUserId = valueDes;
          break;
        case r'display_name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.displayName = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.role = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.status = valueDes;
          break;
        case r'invited_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.invitedAt = valueDes;
          break;
        case r'joined_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.joinedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BusinessMember deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BusinessMemberBuilder();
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

