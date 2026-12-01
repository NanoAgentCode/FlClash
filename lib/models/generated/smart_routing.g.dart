// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../smart_routing.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SmartRule _$SmartRuleFromJson(Map<String, dynamic> json) => _SmartRule(
  $enumDecode(_$SmartRuleKindEnumMap, json['kind']),
  json['value'] as String,
);

Map<String, dynamic> _$SmartRuleToJson(_SmartRule instance) =>
    <String, dynamic>{
      'kind': _$SmartRuleKindEnumMap[instance.kind]!,
      'value': instance.value,
    };

const _$SmartRuleKindEnumMap = {
  SmartRuleKind.domain: 'domain',
  SmartRuleKind.suffix: 'suffix',
  SmartRuleKind.keyword: 'keyword',
  SmartRuleKind.ipv4: 'ipv4',
  SmartRuleKind.ipv6: 'ipv6',
};

_SmartCategory _$SmartCategoryFromJson(Map<String, dynamic> json) =>
    _SmartCategory(
      id: json['id'] as String,
      name: json['name'] as String?,
      exitId: json['exitId'] as String?,
      rules:
          (json['rules'] as List<dynamic>?)
              ?.map((e) => SmartRule.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      excludedProfileIds:
          (json['excludedProfileIds'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toSet() ??
          const {},
      lockExit: json['lockExit'] as bool? ?? false,
    );

Map<String, dynamic> _$SmartCategoryToJson(_SmartCategory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'exitId': instance.exitId,
      'rules': instance.rules,
      'excludedProfileIds': instance.excludedProfileIds.toList(),
      'lockExit': instance.lockExit,
    };

_SmartRoutingSettings _$SmartRoutingSettingsFromJson(
  Map<String, dynamic> json,
) => _SmartRoutingSettings(
  enabled: json['enabled'] as bool? ?? false,
  profileIds:
      (json['profileIds'] as List<dynamic>?)
          ?.map((e) => (e as num).toInt())
          .toSet() ??
      const {},
  defaultExitId: json['defaultExitId'] as String?,
  categories:
      (json['categories'] as List<dynamic>?)
          ?.map((e) => SmartCategory.fromJson(e as Map<String, dynamic>))
          .toList() ??
      defaultSmartCategories,
  deprioritizedNodeIds:
      (json['deprioritizedNodeIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toSet() ??
      const {},
);

Map<String, dynamic> _$SmartRoutingSettingsToJson(
  _SmartRoutingSettings instance,
) => <String, dynamic>{
  'enabled': instance.enabled,
  'profileIds': instance.profileIds.toList(),
  'defaultExitId': instance.defaultExitId,
  'categories': instance.categories,
  'deprioritizedNodeIds': instance.deprioritizedNodeIds.toList(),
};
