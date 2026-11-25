//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'business_member_invite.g.dart';

/// BusinessMemberInvite
///
/// Properties:
/// * [matrixUserId] 
@BuiltValue()
abstract class BusinessMemberInvite implements Built<BusinessMemberInvite, BusinessMemberInviteBuilder> {
  @BuiltValueField(wireName: r'matrix_user_id')
  String get matrixUserId;

  BusinessMemberInvite._();

  factory BusinessMemberInvite([void updates(BusinessMemberInviteBuilder b)]) = _$BusinessMemberInvite;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BusinessMemberInviteBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<BusinessMemberInvite> get serializer => _$BusinessMemberInviteSerializer();
}

class _$BusinessMemberInviteSerializer implements PrimitiveSerializer<BusinessMemberInvite> {
  @override
  final Iterable<Type> types = const [BusinessMemberInvite, _$BusinessMemberInvite];

  @override
  final String wireName = r'BusinessMemberInvite';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BusinessMemberInvite object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'matrix_user_id';
    yield serializers.serialize(
      object.matrixUserId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    BusinessMemberInvite object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required BusinessMemberInviteBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'matrix_user_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.matrixUserId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BusinessMemberInvite deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BusinessMemberInviteBuilder();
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

