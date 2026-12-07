//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'business_verify_code.g.dart';

/// The code from the company's Data Box letter (e.g. `WA2FS593`).
///
/// Properties:
/// * [code] 
@BuiltValue()
abstract class BusinessVerifyCode implements Built<BusinessVerifyCode, BusinessVerifyCodeBuilder> {
  @BuiltValueField(wireName: r'code')
  String get code;

  BusinessVerifyCode._();

  factory BusinessVerifyCode([void updates(BusinessVerifyCodeBuilder b)]) = _$BusinessVerifyCode;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BusinessVerifyCodeBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<BusinessVerifyCode> get serializer => _$BusinessVerifyCodeSerializer();
}

class _$BusinessVerifyCodeSerializer implements PrimitiveSerializer<BusinessVerifyCode> {
  @override
  final Iterable<Type> types = const [BusinessVerifyCode, _$BusinessVerifyCode];

  @override
  final String wireName = r'BusinessVerifyCode';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BusinessVerifyCode object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'code';
    yield serializers.serialize(
      object.code,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    BusinessVerifyCode object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required BusinessVerifyCodeBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.code = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BusinessVerifyCode deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BusinessVerifyCodeBuilder();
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

