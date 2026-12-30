// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'storage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavedReader _$SavedReaderFromJson(Map<String, dynamic> json) => SavedReader(
  (json['page'] as num).toInt(),
  json['back'] as bool,
  json['dark'] as bool,
  json['informed'] as bool,
  (json['marks'] as List<dynamic>).map((e) => (e as num).toInt()).toSet(),
  _$recordConvertNullable(
    json['edition'],
    ($jsonValue) => (
      id: $jsonValue['id'] as String,
      language: $jsonValue['language'] as String,
      name: $jsonValue['name'] as String,
      tafsir: $jsonValue['tafsir'] as bool,
    ),
  ),
  _$recordConvertNullable(
    json['voice'],
    ($jsonValue) => (
      id: ($jsonValue['id'] as num).toInt(),
      name: $jsonValue['name'] as String,
      style: $jsonValue['style'] as String?,
    ),
  ),
  tajweed: json['tajweed'] as bool? ?? false,
  bluetoothResume: json['bluetoothResume'] as bool? ?? true,
);

Map<String, dynamic> _$SavedReaderToJson(SavedReader instance) =>
    <String, dynamic>{
      'page': instance.page,
      'back': instance.back,
      'dark': instance.dark,
      'informed': instance.informed,
      'tajweed': instance.tajweed,
      'bluetoothResume': instance.bluetoothResume,
      'marks': instance.marks.toList(),
      'edition': instance.edition == null
          ? null
          : <String, dynamic>{
              'id': instance.edition!.id,
              'language': instance.edition!.language,
              'name': instance.edition!.name,
              'tafsir': instance.edition!.tafsir,
            },
      'voice': instance.voice == null
          ? null
          : <String, dynamic>{
              'id': instance.voice!.id,
              'name': instance.voice!.name,
              'style': instance.voice!.style,
            },
    };

$Rec? _$recordConvertNullable<$Rec>(
  Object? value,
  $Rec Function(Map) convert,
) => value == null ? null : convert(value as Map<String, dynamic>);
