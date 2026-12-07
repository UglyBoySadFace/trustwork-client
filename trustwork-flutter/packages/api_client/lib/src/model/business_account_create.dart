//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'business_account_create.g.dart';

/// Apply for a business account for the company with this IČO.  The name is taken from the business register, not from the client. `authorized` is the applicant's confirmation that they may represent the company; it must be true.
///
/// Properties:
/// * [ico] 
/// * [description] 
/// * [logoUrl] 
/// * [authorized] 
@BuiltValue()
abstract class BusinessAccountCreate implements Built<BusinessAccountCreate, BusinessAccountCreateBuilder> {
  @BuiltValueField(wireName: r'ico')
  String get ico;

  @BuiltValueField(wireName: r'description')
  String? get description;

  @BuiltValueField(wireName: r'logo_url')
  String? get logoUrl;

  @BuiltValueField(wireName: r'authorized')
  bool? get authorized;

  BusinessAccountCreate._();

  factory BusinessAccountCreate([void updates(BusinessAccountCreateBuilder b)]) = _$BusinessAccountCreate;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BusinessAccountCreateBuilder b) => b
      ..authorized = false;

  @BuiltValueSerializer(custom: true)
  static Serializer<BusinessAccountCreate> get serializer => _$BusinessAccountCreateSerializer();
}

class _$BusinessAccountCreateSerializer implements PrimitiveSerializer<BusinessAccountCreate> {
  @override
  final Iterable<Type> types = const [BusinessAccountCreate, _$BusinessAccountCreate];

  @override
  final String wireName = r'BusinessAccountCreate';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BusinessAccountCreate object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'ico';
    yield serializers.serialize(
      object.ico,
      specifiedType: const FullType(String),
    );
    if (object.description != null) {
      yield r'description';
      yield serializers.serialize(
        object.description,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.logoUrl != null) {
      yield r'logo_url';
      yield serializers.serialize(
        object.logoUrl,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.authorized != null) {
      yield r'authorized';
      yield serializers.serialize(
        object.authorized,
        specifiedType: const FullType(bool),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    BusinessAccountCreate object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required BusinessAccountCreateBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'ico':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.ico = valueDes;
          break;
        case r'description':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.description = valueDes;
          break;
        case r'logo_url':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.logoUrl = valueDes;
          break;
        case r'authorized':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.authorized = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BusinessAccountCreate deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BusinessAccountCreateBuilder();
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

