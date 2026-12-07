//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'extra_id_update.g.dart';

/// Edit an Extra ID. Only the fields present in the body change; null clears `note` / `picture_url`. The label cannot be cleared.
///
/// Properties:
/// * [label] 
/// * [note] 
/// * [pictureUrl] 
@BuiltValue()
abstract class ExtraIdUpdate implements Built<ExtraIdUpdate, ExtraIdUpdateBuilder> {
  @BuiltValueField(wireName: r'label')
  String? get label;

  @BuiltValueField(wireName: r'note')
  String? get note;

  @BuiltValueField(wireName: r'picture_url')
  String? get pictureUrl;

  ExtraIdUpdate._();

  factory ExtraIdUpdate([void updates(ExtraIdUpdateBuilder b)]) = _$ExtraIdUpdate;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ExtraIdUpdateBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExtraIdUpdate> get serializer => _$ExtraIdUpdateSerializer();
}

class _$ExtraIdUpdateSerializer implements PrimitiveSerializer<ExtraIdUpdate> {
  @override
  final Iterable<Type> types = const [ExtraIdUpdate, _$ExtraIdUpdate];

  @override
  final String wireName = r'ExtraIdUpdate';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExtraIdUpdate object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.label != null) {
      yield r'label';
      yield serializers.serialize(
        object.label,
        specifiedType: const FullType.nullable(String),
      );
    }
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
    ExtraIdUpdate object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ExtraIdUpdateBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'label':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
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
  ExtraIdUpdate deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ExtraIdUpdateBuilder();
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

