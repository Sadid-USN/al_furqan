// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'response_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ResponseData<T> {

 Headers get headers; T get data;
/// Create a copy of ResponseData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ResponseDataCopyWith<T, ResponseData<T>> get copyWith => _$ResponseDataCopyWithImpl<T, ResponseData<T>>(this as ResponseData<T>, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ResponseData<T>;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ResponseData<T>&&(identical(other.headers, _this.headers) || other.headers == _this.headers)&&const DeepCollectionEquality().equals(other.data, _this.data));
}


@override
int get hashCode {
  final _this = this as ResponseData<T>;
  return Object.hash(runtimeType,_this.headers,const DeepCollectionEquality().hash(_this.data));
}

@override
String toString() {
  final _this = this as ResponseData<T>;
  return 'ResponseData<$T>(headers: ${_this.headers}, data: ${_this.data})';
}


}

/// @nodoc
abstract mixin class $ResponseDataCopyWith<T,$Res>  {
  factory $ResponseDataCopyWith(ResponseData<T> value, $Res Function(ResponseData<T>) _then) = _$ResponseDataCopyWithImpl;
@useResult
$Res call({
 Headers headers, T data
});




}
/// @nodoc
class _$ResponseDataCopyWithImpl<T,$Res>
    implements $ResponseDataCopyWith<T, $Res> {
  _$ResponseDataCopyWithImpl(this._self, this._then);

  final ResponseData<T> _self;
  final $Res Function(ResponseData<T>) _then;

/// Create a copy of ResponseData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? headers = null,Object? data = freezed,}) {
  return _then(ResponseData(
headers: null == headers ? _self.headers : headers // ignore: cast_nullable_to_non_nullable
as Headers,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as T,
  ));
}

}


/// Adds pattern-matching-related methods to [ResponseData].
extension ResponseDataPatterns<T> on ResponseData<T> {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ResponseData<T> value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ResponseData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ResponseData<T> value)  $default,){
final _that = this;
switch (_that) {
case _ResponseData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ResponseData<T> value)?  $default,){
final _that = this;
switch (_that) {
case _ResponseData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Headers headers,  T data)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ResponseData() when $default != null:
return $default(_that.headers,_that.data);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Headers headers,  T data)  $default,) {final _that = this;
switch (_that) {
case _ResponseData():
return $default(_that.headers,_that.data);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Headers headers,  T data)?  $default,) {final _that = this;
switch (_that) {
case _ResponseData() when $default != null:
return $default(_that.headers,_that.data);case _:
  return null;

}
}

}

/// @nodoc


class _ResponseData<T> extends ResponseData<T> {
  const _ResponseData({required this.headers, required this.data}): super._();
  

@override final  Headers headers;
@override final  T data;

/// Create a copy of ResponseData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ResponseDataCopyWith<T, _ResponseData<T>> get copyWith => __$ResponseDataCopyWithImpl<T, _ResponseData<T>>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ResponseData<T>&&(identical(other.headers, headers) || other.headers == headers)&&const DeepCollectionEquality().equals(other.data, data));
}


@override
int get hashCode {
    return Object.hash(runtimeType,headers,const DeepCollectionEquality().hash(data));
}

@override
String toString() {
    return 'ResponseData<$T>(headers: $headers, data: $data)';
}


}

/// @nodoc
abstract mixin class _$ResponseDataCopyWith<T,$Res> implements $ResponseDataCopyWith<T, $Res> {
  factory _$ResponseDataCopyWith(_ResponseData<T> value, $Res Function(_ResponseData<T>) _then) = __$ResponseDataCopyWithImpl;
@override @useResult
$Res call({
 Headers headers, T data
});




}
/// @nodoc
class __$ResponseDataCopyWithImpl<T,$Res>
    implements _$ResponseDataCopyWith<T, $Res> {
  __$ResponseDataCopyWithImpl(this._self, this._then);

  final _ResponseData<T> _self;
  final $Res Function(_ResponseData<T>) _then;

/// Create a copy of ResponseData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? headers = null,Object? data = freezed,}) {
  return _then(_ResponseData<T>(
headers: null == headers ? _self.headers : headers // ignore: cast_nullable_to_non_nullable
as Headers,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as T,
  ));
}


}

// dart format on
