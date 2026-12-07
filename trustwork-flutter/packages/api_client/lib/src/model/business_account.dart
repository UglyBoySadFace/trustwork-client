//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'business_account.g.dart';

/// A business account as the current user sees it.  `status` is the account's state: `pending_verification` (waiting for the code sent to the company's Data Box), `approved`, `rejected`, or `pending` (an application from before IČO verification, awaiting staff review). `my_status` is the caller's membership (`invited` / `joined`) and `my_role` their role (`admin` / `regular`). `is_active` marks the account the caller is currently switched into.
///
/// Properties:
/// * [id] 
/// * [name] 
/// * [description] 
/// * [logoUrl] 
/// * [ico] 
/// * [dataBoxId] 
/// * [status] 
/// * [myRole] 
/// * [myStatus] 
/// * [isActive] 
/// * [memberCount] 
/// * [createdAt] 
@BuiltValue()
abstract class BusinessAccount implements Built<BusinessAccount, BusinessAccountBuilder> {
  @BuiltValueField(wireName: r'id')
  int get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'description')
  String? get description;

  @BuiltValueField(wireName: r'logo_url')
  String? get logoUrl;

  @BuiltValueField(wireName: r'ico')
  String? get ico;

  @BuiltValueField(wireName: r'data_box_id')
  String? get dataBoxId;

  @BuiltValueField(wireName: r'status')
  String get status;

  @BuiltValueField(wireName: r'my_role')
  String get myRole;

  @BuiltValueField(wireName: r'my_status')
  String get myStatus;

  @BuiltValueField(wireName: r'is_active')
  bool? get isActive;

  @BuiltValueField(wireName: r'member_count')
  int? get memberCount;

  @BuiltValueField(wireName: r'created_at')
  DateTime get createdAt;

  BusinessAccount._();

  factory BusinessAccount([void updates(BusinessAccountBuilder b)]) = _$BusinessAccount;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BusinessAccountBuilder b) => b
      ..isActive = false
      ..memberCount = 0;

  @BuiltValueSerializer(custom: true)
  static Serializer<BusinessAccount> get serializer => _$BusinessAccountSerializer();
}

class _$BusinessAccountSerializer implements PrimitiveSerializer<BusinessAccount> {
  @override
  final Iterable<Type> types = const [BusinessAccount, _$BusinessAccount];

  @override
  final String wireName = r'BusinessAccount';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BusinessAccount object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(int),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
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
    if (object.ico != null) {
      yield r'ico';
      yield serializers.serialize(
        object.ico,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.dataBoxId != null) {
      yield r'data_box_id';
      yield serializers.serialize(
        object.dataBoxId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(String),
    );
    yield r'my_role';
    yield serializers.serialize(
      object.myRole,
      specifiedType: const FullType(String),
    );
    yield r'my_status';
    yield serializers.serialize(
      object.myStatus,
      specifiedType: const FullType(String),
    );
    if (object.isActive != null) {
      yield r'is_active';
      yield serializers.serialize(
        object.isActive,
        specifiedType: const FullType(bool),
      );
    }
    if (object.memberCount != null) {
      yield r'member_count';
      yield serializers.serialize(
        object.memberCount,
        specifiedType: const FullType(int),
      );
    }
    yield r'created_at';
    yield serializers.serialize(
      object.createdAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    BusinessAccount object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required BusinessAccountBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.id = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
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
        case r'ico':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.ico = valueDes;
          break;
        case r'data_box_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.dataBoxId = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.status = valueDes;
          break;
        case r'my_role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.myRole = valueDes;
          break;
        case r'my_status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.myStatus = valueDes;
          break;
        case r'is_active':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.isActive = valueDes;
          break;
        case r'member_count':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.memberCount = valueDes;
          break;
        case r'created_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.createdAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BusinessAccount deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BusinessAccountBuilder();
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

