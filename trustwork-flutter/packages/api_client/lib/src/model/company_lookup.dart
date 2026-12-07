//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'company_lookup.g.dart';

/// A company from the Czech business register (ARES), looked up by IČO.
///
/// Properties:
/// * [ico] 
/// * [name] 
/// * [dataBoxId] 
@BuiltValue()
abstract class CompanyLookup implements Built<CompanyLookup, CompanyLookupBuilder> {
  @BuiltValueField(wireName: r'ico')
  String get ico;

  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'data_box_id')
  String? get dataBoxId;

  CompanyLookup._();

  factory CompanyLookup([void updates(CompanyLookupBuilder b)]) = _$CompanyLookup;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CompanyLookupBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CompanyLookup> get serializer => _$CompanyLookupSerializer();
}

class _$CompanyLookupSerializer implements PrimitiveSerializer<CompanyLookup> {
  @override
  final Iterable<Type> types = const [CompanyLookup, _$CompanyLookup];

  @override
  final String wireName = r'CompanyLookup';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CompanyLookup object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'ico';
    yield serializers.serialize(
      object.ico,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    if (object.dataBoxId != null) {
      yield r'data_box_id';
      yield serializers.serialize(
        object.dataBoxId,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CompanyLookup object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CompanyLookupBuilder result,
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
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'data_box_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.dataBoxId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CompanyLookup deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CompanyLookupBuilder();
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

