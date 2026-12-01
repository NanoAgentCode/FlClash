// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of '../smart_routing.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SmartRule {

 SmartRuleKind get kind; String get value;
/// Create a copy of SmartRule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SmartRuleCopyWith<SmartRule> get copyWith => _$SmartRuleCopyWithImpl<SmartRule>(this as SmartRule, _$identity);

  /// Serializes this SmartRule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SmartRule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SmartRule&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.value, _this.value) || other.value == _this.value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SmartRule;
  return Object.hash(runtimeType,_this.kind,_this.value);
}

@override
String toString() {
  final _this = this as SmartRule;
  return 'SmartRule(kind: ${_this.kind}, value: ${_this.value})';
}


}

/// @nodoc
abstract mixin class $SmartRuleCopyWith<$Res>  {
  factory $SmartRuleCopyWith(SmartRule value, $Res Function(SmartRule) _then) = _$SmartRuleCopyWithImpl;
@useResult
$Res call({
 SmartRuleKind kind, String value
});




}
/// @nodoc
class _$SmartRuleCopyWithImpl<$Res>
    implements $SmartRuleCopyWith<$Res> {
  _$SmartRuleCopyWithImpl(this._self, this._then);

  final SmartRule _self;
  final $Res Function(SmartRule) _then;

/// Create a copy of SmartRule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? value = null,}) {
  return _then(SmartRule(
null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SmartRuleKind,null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SmartRule].
extension SmartRulePatterns on SmartRule {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SmartRule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SmartRule() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SmartRule value)  $default,){
final _that = this;
switch (_that) {
case _SmartRule():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SmartRule value)?  $default,){
final _that = this;
switch (_that) {
case _SmartRule() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SmartRuleKind kind,  String value)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SmartRule() when $default != null:
return $default(_that.kind,_that.value);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SmartRuleKind kind,  String value)  $default,) {final _that = this;
switch (_that) {
case _SmartRule():
return $default(_that.kind,_that.value);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SmartRuleKind kind,  String value)?  $default,) {final _that = this;
switch (_that) {
case _SmartRule() when $default != null:
return $default(_that.kind,_that.value);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SmartRule implements SmartRule {
  const _SmartRule(this.kind, this.value);
  factory _SmartRule.fromJson(Map<String, dynamic> json) => _$SmartRuleFromJson(json);

@override final  SmartRuleKind kind;
@override final  String value;

/// Create a copy of SmartRule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SmartRuleCopyWith<_SmartRule> get copyWith => __$SmartRuleCopyWithImpl<_SmartRule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SmartRuleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SmartRule&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,value);
}

@override
String toString() {
    return 'SmartRule(kind: $kind, value: $value)';
}


}

/// @nodoc
abstract mixin class _$SmartRuleCopyWith<$Res> implements $SmartRuleCopyWith<$Res> {
  factory _$SmartRuleCopyWith(_SmartRule value, $Res Function(_SmartRule) _then) = __$SmartRuleCopyWithImpl;
@override @useResult
$Res call({
 SmartRuleKind kind, String value
});




}
/// @nodoc
class __$SmartRuleCopyWithImpl<$Res>
    implements _$SmartRuleCopyWith<$Res> {
  __$SmartRuleCopyWithImpl(this._self, this._then);

  final _SmartRule _self;
  final $Res Function(_SmartRule) _then;

/// Create a copy of SmartRule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? value = null,}) {
  return _then(_SmartRule(
null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SmartRuleKind,null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SmartCategory {

 String get id; String? get name; String? get exitId; List<SmartRule> get rules; Set<int> get excludedProfileIds; bool get lockExit;
/// Create a copy of SmartCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SmartCategoryCopyWith<SmartCategory> get copyWith => _$SmartCategoryCopyWithImpl<SmartCategory>(this as SmartCategory, _$identity);

  /// Serializes this SmartCategory to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SmartCategory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SmartCategory&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.exitId, _this.exitId) || other.exitId == _this.exitId)&&const DeepCollectionEquality().equals(other.rules, _this.rules)&&const DeepCollectionEquality().equals(other.excludedProfileIds, _this.excludedProfileIds)&&(identical(other.lockExit, _this.lockExit) || other.lockExit == _this.lockExit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SmartCategory;
  return Object.hash(runtimeType,_this.id,_this.name,_this.exitId,const DeepCollectionEquality().hash(_this.rules),const DeepCollectionEquality().hash(_this.excludedProfileIds),_this.lockExit);
}

@override
String toString() {
  final _this = this as SmartCategory;
  return 'SmartCategory(id: ${_this.id}, name: ${_this.name}, exitId: ${_this.exitId}, rules: ${_this.rules}, excludedProfileIds: ${_this.excludedProfileIds}, lockExit: ${_this.lockExit})';
}


}

/// @nodoc
abstract mixin class $SmartCategoryCopyWith<$Res>  {
  factory $SmartCategoryCopyWith(SmartCategory value, $Res Function(SmartCategory) _then) = _$SmartCategoryCopyWithImpl;
@useResult
$Res call({
 String id, String? name, String? exitId, List<SmartRule> rules, Set<int> excludedProfileIds, bool lockExit
});




}
/// @nodoc
class _$SmartCategoryCopyWithImpl<$Res>
    implements $SmartCategoryCopyWith<$Res> {
  _$SmartCategoryCopyWithImpl(this._self, this._then);

  final SmartCategory _self;
  final $Res Function(SmartCategory) _then;

/// Create a copy of SmartCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = freezed,Object? exitId = freezed,Object? rules = null,Object? excludedProfileIds = null,Object? lockExit = null,}) {
  return _then(SmartCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,exitId: freezed == exitId ? _self.exitId : exitId // ignore: cast_nullable_to_non_nullable
as String?,rules: null == rules ? _self.rules : rules // ignore: cast_nullable_to_non_nullable
as List<SmartRule>,excludedProfileIds: null == excludedProfileIds ? _self.excludedProfileIds : excludedProfileIds // ignore: cast_nullable_to_non_nullable
as Set<int>,lockExit: null == lockExit ? _self.lockExit : lockExit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SmartCategory].
extension SmartCategoryPatterns on SmartCategory {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SmartCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SmartCategory() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SmartCategory value)  $default,){
final _that = this;
switch (_that) {
case _SmartCategory():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SmartCategory value)?  $default,){
final _that = this;
switch (_that) {
case _SmartCategory() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? name,  String? exitId,  List<SmartRule> rules,  Set<int> excludedProfileIds,  bool lockExit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SmartCategory() when $default != null:
return $default(_that.id,_that.name,_that.exitId,_that.rules,_that.excludedProfileIds,_that.lockExit);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? name,  String? exitId,  List<SmartRule> rules,  Set<int> excludedProfileIds,  bool lockExit)  $default,) {final _that = this;
switch (_that) {
case _SmartCategory():
return $default(_that.id,_that.name,_that.exitId,_that.rules,_that.excludedProfileIds,_that.lockExit);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? name,  String? exitId,  List<SmartRule> rules,  Set<int> excludedProfileIds,  bool lockExit)?  $default,) {final _that = this;
switch (_that) {
case _SmartCategory() when $default != null:
return $default(_that.id,_that.name,_that.exitId,_that.rules,_that.excludedProfileIds,_that.lockExit);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SmartCategory extends SmartCategory {
  const _SmartCategory({required this.id, this.name, this.exitId,  List<SmartRule> rules = const [],  Set<int> excludedProfileIds = const {}, this.lockExit = false}): _rules = rules,_excludedProfileIds = excludedProfileIds,super._();
  factory _SmartCategory.fromJson(Map<String, dynamic> json) => _$SmartCategoryFromJson(json);

@override final  String id;
@override final  String? name;
@override final  String? exitId;
 final  List<SmartRule> _rules;
@override@JsonKey() List<SmartRule> get rules {
  if (_rules is EqualUnmodifiableListView) return _rules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_rules);
}

 final  Set<int> _excludedProfileIds;
@override@JsonKey() Set<int> get excludedProfileIds {
  if (_excludedProfileIds is EqualUnmodifiableSetView) return _excludedProfileIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_excludedProfileIds);
}

@override@JsonKey() final  bool lockExit;

/// Create a copy of SmartCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SmartCategoryCopyWith<_SmartCategory> get copyWith => __$SmartCategoryCopyWithImpl<_SmartCategory>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SmartCategoryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SmartCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.exitId, exitId) || other.exitId == exitId)&&const DeepCollectionEquality().equals(other.rules, _rules)&&const DeepCollectionEquality().equals(other.excludedProfileIds, _excludedProfileIds)&&(identical(other.lockExit, lockExit) || other.lockExit == lockExit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,exitId,const DeepCollectionEquality().hash(_rules),const DeepCollectionEquality().hash(_excludedProfileIds),lockExit);
}

@override
String toString() {
    return 'SmartCategory(id: $id, name: $name, exitId: $exitId, rules: $rules, excludedProfileIds: $excludedProfileIds, lockExit: $lockExit)';
}


}

/// @nodoc
abstract mixin class _$SmartCategoryCopyWith<$Res> implements $SmartCategoryCopyWith<$Res> {
  factory _$SmartCategoryCopyWith(_SmartCategory value, $Res Function(_SmartCategory) _then) = __$SmartCategoryCopyWithImpl;
@override @useResult
$Res call({
 String id, String? name, String? exitId, List<SmartRule> rules, Set<int> excludedProfileIds, bool lockExit
});




}
/// @nodoc
class __$SmartCategoryCopyWithImpl<$Res>
    implements _$SmartCategoryCopyWith<$Res> {
  __$SmartCategoryCopyWithImpl(this._self, this._then);

  final _SmartCategory _self;
  final $Res Function(_SmartCategory) _then;

/// Create a copy of SmartCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = freezed,Object? exitId = freezed,Object? rules = null,Object? excludedProfileIds = null,Object? lockExit = null,}) {
  return _then(_SmartCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,exitId: freezed == exitId ? _self.exitId : exitId // ignore: cast_nullable_to_non_nullable
as String?,rules: null == rules ? _self._rules : rules // ignore: cast_nullable_to_non_nullable
as List<SmartRule>,excludedProfileIds: null == excludedProfileIds ? _self._excludedProfileIds : excludedProfileIds // ignore: cast_nullable_to_non_nullable
as Set<int>,lockExit: null == lockExit ? _self.lockExit : lockExit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SmartRoutingSettings {

 bool get enabled; Set<int> get profileIds; String? get defaultExitId; List<SmartCategory> get categories; Set<String> get deprioritizedNodeIds;
/// Create a copy of SmartRoutingSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SmartRoutingSettingsCopyWith<SmartRoutingSettings> get copyWith => _$SmartRoutingSettingsCopyWithImpl<SmartRoutingSettings>(this as SmartRoutingSettings, _$identity);

  /// Serializes this SmartRoutingSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SmartRoutingSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SmartRoutingSettings&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&const DeepCollectionEquality().equals(other.profileIds, _this.profileIds)&&(identical(other.defaultExitId, _this.defaultExitId) || other.defaultExitId == _this.defaultExitId)&&const DeepCollectionEquality().equals(other.categories, _this.categories)&&const DeepCollectionEquality().equals(other.deprioritizedNodeIds, _this.deprioritizedNodeIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SmartRoutingSettings;
  return Object.hash(runtimeType,_this.enabled,const DeepCollectionEquality().hash(_this.profileIds),_this.defaultExitId,const DeepCollectionEquality().hash(_this.categories),const DeepCollectionEquality().hash(_this.deprioritizedNodeIds));
}

@override
String toString() {
  final _this = this as SmartRoutingSettings;
  return 'SmartRoutingSettings(enabled: ${_this.enabled}, profileIds: ${_this.profileIds}, defaultExitId: ${_this.defaultExitId}, categories: ${_this.categories}, deprioritizedNodeIds: ${_this.deprioritizedNodeIds})';
}


}

/// @nodoc
abstract mixin class $SmartRoutingSettingsCopyWith<$Res>  {
  factory $SmartRoutingSettingsCopyWith(SmartRoutingSettings value, $Res Function(SmartRoutingSettings) _then) = _$SmartRoutingSettingsCopyWithImpl;
@useResult
$Res call({
 bool enabled, Set<int> profileIds, String? defaultExitId, List<SmartCategory> categories, Set<String> deprioritizedNodeIds
});




}
/// @nodoc
class _$SmartRoutingSettingsCopyWithImpl<$Res>
    implements $SmartRoutingSettingsCopyWith<$Res> {
  _$SmartRoutingSettingsCopyWithImpl(this._self, this._then);

  final SmartRoutingSettings _self;
  final $Res Function(SmartRoutingSettings) _then;

/// Create a copy of SmartRoutingSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? profileIds = null,Object? defaultExitId = freezed,Object? categories = null,Object? deprioritizedNodeIds = null,}) {
  return _then(SmartRoutingSettings(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,profileIds: null == profileIds ? _self.profileIds : profileIds // ignore: cast_nullable_to_non_nullable
as Set<int>,defaultExitId: freezed == defaultExitId ? _self.defaultExitId : defaultExitId // ignore: cast_nullable_to_non_nullable
as String?,categories: null == categories ? _self.categories : categories // ignore: cast_nullable_to_non_nullable
as List<SmartCategory>,deprioritizedNodeIds: null == deprioritizedNodeIds ? _self.deprioritizedNodeIds : deprioritizedNodeIds // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [SmartRoutingSettings].
extension SmartRoutingSettingsPatterns on SmartRoutingSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SmartRoutingSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SmartRoutingSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SmartRoutingSettings value)  $default,){
final _that = this;
switch (_that) {
case _SmartRoutingSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SmartRoutingSettings value)?  $default,){
final _that = this;
switch (_that) {
case _SmartRoutingSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enabled,  Set<int> profileIds,  String? defaultExitId,  List<SmartCategory> categories,  Set<String> deprioritizedNodeIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SmartRoutingSettings() when $default != null:
return $default(_that.enabled,_that.profileIds,_that.defaultExitId,_that.categories,_that.deprioritizedNodeIds);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enabled,  Set<int> profileIds,  String? defaultExitId,  List<SmartCategory> categories,  Set<String> deprioritizedNodeIds)  $default,) {final _that = this;
switch (_that) {
case _SmartRoutingSettings():
return $default(_that.enabled,_that.profileIds,_that.defaultExitId,_that.categories,_that.deprioritizedNodeIds);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enabled,  Set<int> profileIds,  String? defaultExitId,  List<SmartCategory> categories,  Set<String> deprioritizedNodeIds)?  $default,) {final _that = this;
switch (_that) {
case _SmartRoutingSettings() when $default != null:
return $default(_that.enabled,_that.profileIds,_that.defaultExitId,_that.categories,_that.deprioritizedNodeIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SmartRoutingSettings implements SmartRoutingSettings {
  const _SmartRoutingSettings({this.enabled = false,  Set<int> profileIds = const {}, this.defaultExitId,  List<SmartCategory> categories = defaultSmartCategories,  Set<String> deprioritizedNodeIds = const {}}): _profileIds = profileIds,_categories = categories,_deprioritizedNodeIds = deprioritizedNodeIds;
  factory _SmartRoutingSettings.fromJson(Map<String, dynamic> json) => _$SmartRoutingSettingsFromJson(json);

@override@JsonKey() final  bool enabled;
 final  Set<int> _profileIds;
@override@JsonKey() Set<int> get profileIds {
  if (_profileIds is EqualUnmodifiableSetView) return _profileIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_profileIds);
}

@override final  String? defaultExitId;
 final  List<SmartCategory> _categories;
@override@JsonKey() List<SmartCategory> get categories {
  if (_categories is EqualUnmodifiableListView) return _categories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_categories);
}

 final  Set<String> _deprioritizedNodeIds;
@override@JsonKey() Set<String> get deprioritizedNodeIds {
  if (_deprioritizedNodeIds is EqualUnmodifiableSetView) return _deprioritizedNodeIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_deprioritizedNodeIds);
}


/// Create a copy of SmartRoutingSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SmartRoutingSettingsCopyWith<_SmartRoutingSettings> get copyWith => __$SmartRoutingSettingsCopyWithImpl<_SmartRoutingSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SmartRoutingSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SmartRoutingSettings&&(identical(other.enabled, enabled) || other.enabled == enabled)&&const DeepCollectionEquality().equals(other.profileIds, _profileIds)&&(identical(other.defaultExitId, defaultExitId) || other.defaultExitId == defaultExitId)&&const DeepCollectionEquality().equals(other.categories, _categories)&&const DeepCollectionEquality().equals(other.deprioritizedNodeIds, _deprioritizedNodeIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,enabled,const DeepCollectionEquality().hash(_profileIds),defaultExitId,const DeepCollectionEquality().hash(_categories),const DeepCollectionEquality().hash(_deprioritizedNodeIds));
}

@override
String toString() {
    return 'SmartRoutingSettings(enabled: $enabled, profileIds: $profileIds, defaultExitId: $defaultExitId, categories: $categories, deprioritizedNodeIds: $deprioritizedNodeIds)';
}


}

/// @nodoc
abstract mixin class _$SmartRoutingSettingsCopyWith<$Res> implements $SmartRoutingSettingsCopyWith<$Res> {
  factory _$SmartRoutingSettingsCopyWith(_SmartRoutingSettings value, $Res Function(_SmartRoutingSettings) _then) = __$SmartRoutingSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool enabled, Set<int> profileIds, String? defaultExitId, List<SmartCategory> categories, Set<String> deprioritizedNodeIds
});




}
/// @nodoc
class __$SmartRoutingSettingsCopyWithImpl<$Res>
    implements _$SmartRoutingSettingsCopyWith<$Res> {
  __$SmartRoutingSettingsCopyWithImpl(this._self, this._then);

  final _SmartRoutingSettings _self;
  final $Res Function(_SmartRoutingSettings) _then;

/// Create a copy of SmartRoutingSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = null,Object? profileIds = null,Object? defaultExitId = freezed,Object? categories = null,Object? deprioritizedNodeIds = null,}) {
  return _then(_SmartRoutingSettings(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,profileIds: null == profileIds ? _self._profileIds : profileIds // ignore: cast_nullable_to_non_nullable
as Set<int>,defaultExitId: freezed == defaultExitId ? _self.defaultExitId : defaultExitId // ignore: cast_nullable_to_non_nullable
as String?,categories: null == categories ? _self._categories : categories // ignore: cast_nullable_to_non_nullable
as List<SmartCategory>,deprioritizedNodeIds: null == deprioritizedNodeIds ? _self._deprioritizedNodeIds : deprioritizedNodeIds // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}


}

// dart format on
