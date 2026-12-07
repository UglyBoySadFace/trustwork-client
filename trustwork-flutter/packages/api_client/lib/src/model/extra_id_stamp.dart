//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'extra_id_stamp.g.dart';

/// The Extra ID a request came through, as only its owner (the target) sees it.
///
/// Properties:
/// * [number] 
/// * [extraId] 
/// * [label] 
/// * [pictureUrl] 
@BuiltValue()
abstract class ExtraIdStamp implements Built<ExtraIdStamp, ExtraIdStampBuilder> {
  @BuiltValueField(wireName: r'number')
  int get number;

  @BuiltValueField(wireName: r'extra_id')
  String get extraId;

  @BuiltValueField(wireName: r'label')
  String get label;

  @BuiltValueField(wireName: r'picture_url')
  String? get pictureUrl;

  ExtraIdStamp._();

  factory ExtraIdStamp([void updates(ExtraIdStampBuilder b)]) = _$ExtraIdStamp;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ExtraIdStampBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExtraIdStamp> get serializer => _$ExtraIdStampSerializer();
}

class _$ExtraIdStampSerializer implements PrimitiveSerializer<ExtraIdStamp> {
  @override
  final Iterable<Type> types = const [ExtraIdStamp, _$ExtraIdStamp];

  @override
  final String wireName = r'ExtraIdStamp';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExtraIdStamp object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'number';
    yield serializers.serialize(
      object.number,
      specifiedType: const FullType(int),
    );
    yield r'extra_id';
    yield serializers.serialize(
      object.extraId,
      specifiedType: const FullType(String),
    );
    yield r'label';
    yield serializers.serialize(
      object.label,
      specifiedType: const FullType(String),
    );
    if (object.pictureUrl != null) {
      yield r'picture_url';
      yield serializers.serialize(
        object.pictureUrl,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ExtraIdStamp object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ExtraIdStampBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'number':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.number = valueDes;
          break;
        case r'extra_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.extraId = valueDes;
          break;
        case r'label':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.label = valueDes;
          break;
        case r'picture_url':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.pictureUrl = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ExtraIdStamp deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ExtraIdStampBuilder();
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

