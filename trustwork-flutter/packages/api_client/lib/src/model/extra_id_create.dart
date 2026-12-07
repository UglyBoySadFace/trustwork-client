//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'extra_id_create.g.dart';

/// ExtraIdCreate
///
/// Properties:
/// * [label] 
/// * [note] 
/// * [pictureUrl] 
@BuiltValue()
abstract class ExtraIdCreate implements Built<ExtraIdCreate, ExtraIdCreateBuilder> {
  @BuiltValueField(wireName: r'label')
  String get label;

  @BuiltValueField(wireName: r'note')
  String? get note;

  @BuiltValueField(wireName: r'picture_url')
  String? get pictureUrl;

  ExtraIdCreate._();

  factory ExtraIdCreate([void updates(ExtraIdCreateBuilder b)]) = _$ExtraIdCreate;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ExtraIdCreateBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExtraIdCreate> get serializer => _$ExtraIdCreateSerializer();
}

class _$ExtraIdCreateSerializer implements PrimitiveSerializer<ExtraIdCreate> {
  @override
  final Iterable<Type> types = const [ExtraIdCreate, _$ExtraIdCreate];

  @override
  final String wireName = r'ExtraIdCreate';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExtraIdCreate object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'label';
    yield serializers.serialize(
      object.label,
      specifiedType: const FullType(String),
    );
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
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
    ExtraIdCreate object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ExtraIdCreateBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'label':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.label = valueDes;
          break;
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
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
  ExtraIdCreate deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ExtraIdCreateBuilder();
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

