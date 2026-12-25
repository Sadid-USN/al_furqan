// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'remote_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RemoteResponse<T> implements DiagnosticableTreeMixin {




@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoteResponse<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>()';
}


}

/// @nodoc
class $RemoteResponseCopyWith<T,$Res>  {
$RemoteResponseCopyWith(RemoteResponse<T> _, $Res Function(RemoteResponse<T>) __);
}


/// Adds pattern-matching-related methods to [RemoteResponse].
extension RemoteResponsePatterns<T> on RemoteResponse<T> {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _DataWithHeaders<T> value)?  dataWithHeaders,TResult Function( _Created<T> value)?  created,TResult Function( _NotModified<T> value)?  notModified,TResult Function( _UnAuthorized<T> value)?  unAuthorized,TResult Function( _Forbidden<T> value)?  forbidden,TResult Function( _ContentTooLarge<T> value)?  contentTooLarge,TResult Function( _BadRequest<T> value)?  badRequest,TResult Function( _NotFound<T> value)?  notFound,TResult Function( _MethodNotAllowed<T> value)?  methodNotAllowed,TResult Function( _TooManyRequest<T> value)?  tooManyRequest,TResult Function( _Conflict<T> value)?  conflict,TResult Function( _Locked<T> value)?  locked,TResult Function( _UpgradeRequired<T> value)?  upgradeRequired,TResult Function( _InternalServerError<T> value)?  internalServerError,TResult Function( _ServiceUnavailable<T> value)?  serviceUnavailable,TResult Function( _UnknownError<T> value)?  unknownError,TResult Function( _NoConnection<T> value)?  noConnection,TResult Function( _ConnectionTimeout<T> value)?  connectionTimeout,TResult Function( _StatusNotHandled<T> value)?  statusNotHandled,TResult Function( _ParsingError<T> value)?  parsingError,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DataWithHeaders() when dataWithHeaders != null:
return dataWithHeaders(_that);case _Created() when created != null:
return created(_that);case _NotModified() when notModified != null:
return notModified(_that);case _UnAuthorized() when unAuthorized != null:
return unAuthorized(_that);case _Forbidden() when forbidden != null:
return forbidden(_that);case _ContentTooLarge() when contentTooLarge != null:
return contentTooLarge(_that);case _BadRequest() when badRequest != null:
return badRequest(_that);case _NotFound() when notFound != null:
return notFound(_that);case _MethodNotAllowed() when methodNotAllowed != null:
return methodNotAllowed(_that);case _TooManyRequest() when tooManyRequest != null:
return tooManyRequest(_that);case _Conflict() when conflict != null:
return conflict(_that);case _Locked() when locked != null:
return locked(_that);case _UpgradeRequired() when upgradeRequired != null:
return upgradeRequired(_that);case _InternalServerError() when internalServerError != null:
return internalServerError(_that);case _ServiceUnavailable() when serviceUnavailable != null:
return serviceUnavailable(_that);case _UnknownError() when unknownError != null:
return unknownError(_that);case _NoConnection() when noConnection != null:
return noConnection(_that);case _ConnectionTimeout() when connectionTimeout != null:
return connectionTimeout(_that);case _StatusNotHandled() when statusNotHandled != null:
return statusNotHandled(_that);case _ParsingError() when parsingError != null:
return parsingError(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _DataWithHeaders<T> value)  dataWithHeaders,required TResult Function( _Created<T> value)  created,required TResult Function( _NotModified<T> value)  notModified,required TResult Function( _UnAuthorized<T> value)  unAuthorized,required TResult Function( _Forbidden<T> value)  forbidden,required TResult Function( _ContentTooLarge<T> value)  contentTooLarge,required TResult Function( _BadRequest<T> value)  badRequest,required TResult Function( _NotFound<T> value)  notFound,required TResult Function( _MethodNotAllowed<T> value)  methodNotAllowed,required TResult Function( _TooManyRequest<T> value)  tooManyRequest,required TResult Function( _Conflict<T> value)  conflict,required TResult Function( _Locked<T> value)  locked,required TResult Function( _UpgradeRequired<T> value)  upgradeRequired,required TResult Function( _InternalServerError<T> value)  internalServerError,required TResult Function( _ServiceUnavailable<T> value)  serviceUnavailable,required TResult Function( _UnknownError<T> value)  unknownError,required TResult Function( _NoConnection<T> value)  noConnection,required TResult Function( _ConnectionTimeout<T> value)  connectionTimeout,required TResult Function( _StatusNotHandled<T> value)  statusNotHandled,required TResult Function( _ParsingError<T> value)  parsingError,}){
final _that = this;
switch (_that) {
case _DataWithHeaders():
return dataWithHeaders(_that);case _Created():
return created(_that);case _NotModified():
return notModified(_that);case _UnAuthorized():
return unAuthorized(_that);case _Forbidden():
return forbidden(_that);case _ContentTooLarge():
return contentTooLarge(_that);case _BadRequest():
return badRequest(_that);case _NotFound():
return notFound(_that);case _MethodNotAllowed():
return methodNotAllowed(_that);case _TooManyRequest():
return tooManyRequest(_that);case _Conflict():
return conflict(_that);case _Locked():
return locked(_that);case _UpgradeRequired():
return upgradeRequired(_that);case _InternalServerError():
return internalServerError(_that);case _ServiceUnavailable():
return serviceUnavailable(_that);case _UnknownError():
return unknownError(_that);case _NoConnection():
return noConnection(_that);case _ConnectionTimeout():
return connectionTimeout(_that);case _StatusNotHandled():
return statusNotHandled(_that);case _ParsingError():
return parsingError(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _DataWithHeaders<T> value)?  dataWithHeaders,TResult? Function( _Created<T> value)?  created,TResult? Function( _NotModified<T> value)?  notModified,TResult? Function( _UnAuthorized<T> value)?  unAuthorized,TResult? Function( _Forbidden<T> value)?  forbidden,TResult? Function( _ContentTooLarge<T> value)?  contentTooLarge,TResult? Function( _BadRequest<T> value)?  badRequest,TResult? Function( _NotFound<T> value)?  notFound,TResult? Function( _MethodNotAllowed<T> value)?  methodNotAllowed,TResult? Function( _TooManyRequest<T> value)?  tooManyRequest,TResult? Function( _Conflict<T> value)?  conflict,TResult? Function( _Locked<T> value)?  locked,TResult? Function( _UpgradeRequired<T> value)?  upgradeRequired,TResult? Function( _InternalServerError<T> value)?  internalServerError,TResult? Function( _ServiceUnavailable<T> value)?  serviceUnavailable,TResult? Function( _UnknownError<T> value)?  unknownError,TResult? Function( _NoConnection<T> value)?  noConnection,TResult? Function( _ConnectionTimeout<T> value)?  connectionTimeout,TResult? Function( _StatusNotHandled<T> value)?  statusNotHandled,TResult? Function( _ParsingError<T> value)?  parsingError,}){
final _that = this;
switch (_that) {
case _DataWithHeaders() when dataWithHeaders != null:
return dataWithHeaders(_that);case _Created() when created != null:
return created(_that);case _NotModified() when notModified != null:
return notModified(_that);case _UnAuthorized() when unAuthorized != null:
return unAuthorized(_that);case _Forbidden() when forbidden != null:
return forbidden(_that);case _ContentTooLarge() when contentTooLarge != null:
return contentTooLarge(_that);case _BadRequest() when badRequest != null:
return badRequest(_that);case _NotFound() when notFound != null:
return notFound(_that);case _MethodNotAllowed() when methodNotAllowed != null:
return methodNotAllowed(_that);case _TooManyRequest() when tooManyRequest != null:
return tooManyRequest(_that);case _Conflict() when conflict != null:
return conflict(_that);case _Locked() when locked != null:
return locked(_that);case _UpgradeRequired() when upgradeRequired != null:
return upgradeRequired(_that);case _InternalServerError() when internalServerError != null:
return internalServerError(_that);case _ServiceUnavailable() when serviceUnavailable != null:
return serviceUnavailable(_that);case _UnknownError() when unknownError != null:
return unknownError(_that);case _NoConnection() when noConnection != null:
return noConnection(_that);case _ConnectionTimeout() when connectionTimeout != null:
return connectionTimeout(_that);case _StatusNotHandled() when statusNotHandled != null:
return statusNotHandled(_that);case _ParsingError() when parsingError != null:
return parsingError(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( ResponseData<T> response)?  dataWithHeaders,TResult Function()?  created,TResult Function()?  notModified,TResult Function()?  unAuthorized,TResult Function( ErrorResponse errorResponse)?  forbidden,TResult Function( ErrorResponse errorResponse)?  contentTooLarge,TResult Function( ErrorResponse errorResponse)?  badRequest,TResult Function( ErrorResponse errorResponse)?  notFound,TResult Function( ErrorResponse errorResponse)?  methodNotAllowed,TResult Function( ErrorResponse errorResponse)?  tooManyRequest,TResult Function( ErrorResponse errorResponse)?  conflict,TResult Function( ErrorResponse errorResponse)?  locked,TResult Function( ErrorResponse errorResponse)?  upgradeRequired,TResult Function()?  internalServerError,TResult Function()?  serviceUnavailable,TResult Function()?  unknownError,TResult Function()?  noConnection,TResult Function()?  connectionTimeout,TResult Function( ErrorResponse response)?  statusNotHandled,TResult Function()?  parsingError,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DataWithHeaders() when dataWithHeaders != null:
return dataWithHeaders(_that.response);case _Created() when created != null:
return created();case _NotModified() when notModified != null:
return notModified();case _UnAuthorized() when unAuthorized != null:
return unAuthorized();case _Forbidden() when forbidden != null:
return forbidden(_that.errorResponse);case _ContentTooLarge() when contentTooLarge != null:
return contentTooLarge(_that.errorResponse);case _BadRequest() when badRequest != null:
return badRequest(_that.errorResponse);case _NotFound() when notFound != null:
return notFound(_that.errorResponse);case _MethodNotAllowed() when methodNotAllowed != null:
return methodNotAllowed(_that.errorResponse);case _TooManyRequest() when tooManyRequest != null:
return tooManyRequest(_that.errorResponse);case _Conflict() when conflict != null:
return conflict(_that.errorResponse);case _Locked() when locked != null:
return locked(_that.errorResponse);case _UpgradeRequired() when upgradeRequired != null:
return upgradeRequired(_that.errorResponse);case _InternalServerError() when internalServerError != null:
return internalServerError();case _ServiceUnavailable() when serviceUnavailable != null:
return serviceUnavailable();case _UnknownError() when unknownError != null:
return unknownError();case _NoConnection() when noConnection != null:
return noConnection();case _ConnectionTimeout() when connectionTimeout != null:
return connectionTimeout();case _StatusNotHandled() when statusNotHandled != null:
return statusNotHandled(_that.response);case _ParsingError() when parsingError != null:
return parsingError();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( ResponseData<T> response)  dataWithHeaders,required TResult Function()  created,required TResult Function()  notModified,required TResult Function()  unAuthorized,required TResult Function( ErrorResponse errorResponse)  forbidden,required TResult Function( ErrorResponse errorResponse)  contentTooLarge,required TResult Function( ErrorResponse errorResponse)  badRequest,required TResult Function( ErrorResponse errorResponse)  notFound,required TResult Function( ErrorResponse errorResponse)  methodNotAllowed,required TResult Function( ErrorResponse errorResponse)  tooManyRequest,required TResult Function( ErrorResponse errorResponse)  conflict,required TResult Function( ErrorResponse errorResponse)  locked,required TResult Function( ErrorResponse errorResponse)  upgradeRequired,required TResult Function()  internalServerError,required TResult Function()  serviceUnavailable,required TResult Function()  unknownError,required TResult Function()  noConnection,required TResult Function()  connectionTimeout,required TResult Function( ErrorResponse response)  statusNotHandled,required TResult Function()  parsingError,}) {final _that = this;
switch (_that) {
case _DataWithHeaders():
return dataWithHeaders(_that.response);case _Created():
return created();case _NotModified():
return notModified();case _UnAuthorized():
return unAuthorized();case _Forbidden():
return forbidden(_that.errorResponse);case _ContentTooLarge():
return contentTooLarge(_that.errorResponse);case _BadRequest():
return badRequest(_that.errorResponse);case _NotFound():
return notFound(_that.errorResponse);case _MethodNotAllowed():
return methodNotAllowed(_that.errorResponse);case _TooManyRequest():
return tooManyRequest(_that.errorResponse);case _Conflict():
return conflict(_that.errorResponse);case _Locked():
return locked(_that.errorResponse);case _UpgradeRequired():
return upgradeRequired(_that.errorResponse);case _InternalServerError():
return internalServerError();case _ServiceUnavailable():
return serviceUnavailable();case _UnknownError():
return unknownError();case _NoConnection():
return noConnection();case _ConnectionTimeout():
return connectionTimeout();case _StatusNotHandled():
return statusNotHandled(_that.response);case _ParsingError():
return parsingError();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( ResponseData<T> response)?  dataWithHeaders,TResult? Function()?  created,TResult? Function()?  notModified,TResult? Function()?  unAuthorized,TResult? Function( ErrorResponse errorResponse)?  forbidden,TResult? Function( ErrorResponse errorResponse)?  contentTooLarge,TResult? Function( ErrorResponse errorResponse)?  badRequest,TResult? Function( ErrorResponse errorResponse)?  notFound,TResult? Function( ErrorResponse errorResponse)?  methodNotAllowed,TResult? Function( ErrorResponse errorResponse)?  tooManyRequest,TResult? Function( ErrorResponse errorResponse)?  conflict,TResult? Function( ErrorResponse errorResponse)?  locked,TResult? Function( ErrorResponse errorResponse)?  upgradeRequired,TResult? Function()?  internalServerError,TResult? Function()?  serviceUnavailable,TResult? Function()?  unknownError,TResult? Function()?  noConnection,TResult? Function()?  connectionTimeout,TResult? Function( ErrorResponse response)?  statusNotHandled,TResult? Function()?  parsingError,}) {final _that = this;
switch (_that) {
case _DataWithHeaders() when dataWithHeaders != null:
return dataWithHeaders(_that.response);case _Created() when created != null:
return created();case _NotModified() when notModified != null:
return notModified();case _UnAuthorized() when unAuthorized != null:
return unAuthorized();case _Forbidden() when forbidden != null:
return forbidden(_that.errorResponse);case _ContentTooLarge() when contentTooLarge != null:
return contentTooLarge(_that.errorResponse);case _BadRequest() when badRequest != null:
return badRequest(_that.errorResponse);case _NotFound() when notFound != null:
return notFound(_that.errorResponse);case _MethodNotAllowed() when methodNotAllowed != null:
return methodNotAllowed(_that.errorResponse);case _TooManyRequest() when tooManyRequest != null:
return tooManyRequest(_that.errorResponse);case _Conflict() when conflict != null:
return conflict(_that.errorResponse);case _Locked() when locked != null:
return locked(_that.errorResponse);case _UpgradeRequired() when upgradeRequired != null:
return upgradeRequired(_that.errorResponse);case _InternalServerError() when internalServerError != null:
return internalServerError();case _ServiceUnavailable() when serviceUnavailable != null:
return serviceUnavailable();case _UnknownError() when unknownError != null:
return unknownError();case _NoConnection() when noConnection != null:
return noConnection();case _ConnectionTimeout() when connectionTimeout != null:
return connectionTimeout();case _StatusNotHandled() when statusNotHandled != null:
return statusNotHandled(_that.response);case _ParsingError() when parsingError != null:
return parsingError();case _:
  return null;

}
}

}

/// @nodoc


class _DataWithHeaders<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _DataWithHeaders(this.response): super._();
  

 final  ResponseData<T> response;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DataWithHeadersCopyWith<T, _DataWithHeaders<T>> get copyWith => __$DataWithHeadersCopyWithImpl<T, _DataWithHeaders<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.dataWithHeaders'))
    ..add(DiagnosticsProperty('response', response));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DataWithHeaders<T>&&(identical(other.response, response) || other.response == response));
}


@override
int get hashCode {
    return Object.hash(runtimeType,response);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.dataWithHeaders(response: $response)';
}


}

/// @nodoc
abstract mixin class _$DataWithHeadersCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$DataWithHeadersCopyWith(_DataWithHeaders<T> value, $Res Function(_DataWithHeaders<T>) _then) = __$DataWithHeadersCopyWithImpl;
@useResult
$Res call({
 ResponseData<T> response
});


$ResponseDataCopyWith<T, $Res> get response;

}
/// @nodoc
class __$DataWithHeadersCopyWithImpl<T,$Res>
    implements _$DataWithHeadersCopyWith<T, $Res> {
  __$DataWithHeadersCopyWithImpl(this._self, this._then);

  final _DataWithHeaders<T> _self;
  final $Res Function(_DataWithHeaders<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? response = null,}) {
  return _then(_DataWithHeaders<T>(
null == response ? _self.response : response // ignore: cast_nullable_to_non_nullable
as ResponseData<T>,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ResponseDataCopyWith<T, $Res> get response {
  
  return $ResponseDataCopyWith<T, $Res>(_self.response, (value) {
    return _then(_self.copyWith(response: value));
  });
}
}

/// @nodoc


class _Created<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _Created(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.created'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Created<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.created()';
}


}




/// @nodoc


class _NotModified<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _NotModified(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.notModified'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotModified<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.notModified()';
}


}




/// @nodoc


class _UnAuthorized<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _UnAuthorized(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.unAuthorized'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UnAuthorized<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.unAuthorized()';
}


}




/// @nodoc


class _Forbidden<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _Forbidden(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ForbiddenCopyWith<T, _Forbidden<T>> get copyWith => __$ForbiddenCopyWithImpl<T, _Forbidden<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.forbidden'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Forbidden<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.forbidden(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$ForbiddenCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$ForbiddenCopyWith(_Forbidden<T> value, $Res Function(_Forbidden<T>) _then) = __$ForbiddenCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$ForbiddenCopyWithImpl<T,$Res>
    implements _$ForbiddenCopyWith<T, $Res> {
  __$ForbiddenCopyWithImpl(this._self, this._then);

  final _Forbidden<T> _self;
  final $Res Function(_Forbidden<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_Forbidden<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _ContentTooLarge<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _ContentTooLarge(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContentTooLargeCopyWith<T, _ContentTooLarge<T>> get copyWith => __$ContentTooLargeCopyWithImpl<T, _ContentTooLarge<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.contentTooLarge'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContentTooLarge<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.contentTooLarge(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$ContentTooLargeCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$ContentTooLargeCopyWith(_ContentTooLarge<T> value, $Res Function(_ContentTooLarge<T>) _then) = __$ContentTooLargeCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$ContentTooLargeCopyWithImpl<T,$Res>
    implements _$ContentTooLargeCopyWith<T, $Res> {
  __$ContentTooLargeCopyWithImpl(this._self, this._then);

  final _ContentTooLarge<T> _self;
  final $Res Function(_ContentTooLarge<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_ContentTooLarge<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _BadRequest<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _BadRequest(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BadRequestCopyWith<T, _BadRequest<T>> get copyWith => __$BadRequestCopyWithImpl<T, _BadRequest<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.badRequest'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BadRequest<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.badRequest(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$BadRequestCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$BadRequestCopyWith(_BadRequest<T> value, $Res Function(_BadRequest<T>) _then) = __$BadRequestCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$BadRequestCopyWithImpl<T,$Res>
    implements _$BadRequestCopyWith<T, $Res> {
  __$BadRequestCopyWithImpl(this._self, this._then);

  final _BadRequest<T> _self;
  final $Res Function(_BadRequest<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_BadRequest<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _NotFound<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _NotFound(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotFoundCopyWith<T, _NotFound<T>> get copyWith => __$NotFoundCopyWithImpl<T, _NotFound<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.notFound'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotFound<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.notFound(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$NotFoundCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$NotFoundCopyWith(_NotFound<T> value, $Res Function(_NotFound<T>) _then) = __$NotFoundCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$NotFoundCopyWithImpl<T,$Res>
    implements _$NotFoundCopyWith<T, $Res> {
  __$NotFoundCopyWithImpl(this._self, this._then);

  final _NotFound<T> _self;
  final $Res Function(_NotFound<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_NotFound<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _MethodNotAllowed<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _MethodNotAllowed(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MethodNotAllowedCopyWith<T, _MethodNotAllowed<T>> get copyWith => __$MethodNotAllowedCopyWithImpl<T, _MethodNotAllowed<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.methodNotAllowed'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MethodNotAllowed<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.methodNotAllowed(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$MethodNotAllowedCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$MethodNotAllowedCopyWith(_MethodNotAllowed<T> value, $Res Function(_MethodNotAllowed<T>) _then) = __$MethodNotAllowedCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$MethodNotAllowedCopyWithImpl<T,$Res>
    implements _$MethodNotAllowedCopyWith<T, $Res> {
  __$MethodNotAllowedCopyWithImpl(this._self, this._then);

  final _MethodNotAllowed<T> _self;
  final $Res Function(_MethodNotAllowed<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_MethodNotAllowed<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _TooManyRequest<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _TooManyRequest(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TooManyRequestCopyWith<T, _TooManyRequest<T>> get copyWith => __$TooManyRequestCopyWithImpl<T, _TooManyRequest<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.tooManyRequest'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TooManyRequest<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.tooManyRequest(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$TooManyRequestCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$TooManyRequestCopyWith(_TooManyRequest<T> value, $Res Function(_TooManyRequest<T>) _then) = __$TooManyRequestCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$TooManyRequestCopyWithImpl<T,$Res>
    implements _$TooManyRequestCopyWith<T, $Res> {
  __$TooManyRequestCopyWithImpl(this._self, this._then);

  final _TooManyRequest<T> _self;
  final $Res Function(_TooManyRequest<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_TooManyRequest<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _Conflict<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _Conflict(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConflictCopyWith<T, _Conflict<T>> get copyWith => __$ConflictCopyWithImpl<T, _Conflict<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.conflict'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Conflict<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.conflict(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$ConflictCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$ConflictCopyWith(_Conflict<T> value, $Res Function(_Conflict<T>) _then) = __$ConflictCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$ConflictCopyWithImpl<T,$Res>
    implements _$ConflictCopyWith<T, $Res> {
  __$ConflictCopyWithImpl(this._self, this._then);

  final _Conflict<T> _self;
  final $Res Function(_Conflict<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_Conflict<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _Locked<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _Locked(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LockedCopyWith<T, _Locked<T>> get copyWith => __$LockedCopyWithImpl<T, _Locked<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.locked'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Locked<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.locked(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$LockedCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$LockedCopyWith(_Locked<T> value, $Res Function(_Locked<T>) _then) = __$LockedCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$LockedCopyWithImpl<T,$Res>
    implements _$LockedCopyWith<T, $Res> {
  __$LockedCopyWithImpl(this._self, this._then);

  final _Locked<T> _self;
  final $Res Function(_Locked<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_Locked<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _UpgradeRequired<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _UpgradeRequired(this.errorResponse): super._();
  

 final  ErrorResponse errorResponse;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpgradeRequiredCopyWith<T, _UpgradeRequired<T>> get copyWith => __$UpgradeRequiredCopyWithImpl<T, _UpgradeRequired<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.upgradeRequired'))
    ..add(DiagnosticsProperty('errorResponse', errorResponse));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpgradeRequired<T>&&(identical(other.errorResponse, errorResponse) || other.errorResponse == errorResponse));
}


@override
int get hashCode {
    return Object.hash(runtimeType,errorResponse);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.upgradeRequired(errorResponse: $errorResponse)';
}


}

/// @nodoc
abstract mixin class _$UpgradeRequiredCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$UpgradeRequiredCopyWith(_UpgradeRequired<T> value, $Res Function(_UpgradeRequired<T>) _then) = __$UpgradeRequiredCopyWithImpl;
@useResult
$Res call({
 ErrorResponse errorResponse
});


$ErrorResponseCopyWith<$Res> get errorResponse;

}
/// @nodoc
class __$UpgradeRequiredCopyWithImpl<T,$Res>
    implements _$UpgradeRequiredCopyWith<T, $Res> {
  __$UpgradeRequiredCopyWithImpl(this._self, this._then);

  final _UpgradeRequired<T> _self;
  final $Res Function(_UpgradeRequired<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorResponse = null,}) {
  return _then(_UpgradeRequired<T>(
null == errorResponse ? _self.errorResponse : errorResponse // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get errorResponse {
  
  return $ErrorResponseCopyWith<$Res>(_self.errorResponse, (value) {
    return _then(_self.copyWith(errorResponse: value));
  });
}
}

/// @nodoc


class _InternalServerError<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _InternalServerError(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.internalServerError'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InternalServerError<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.internalServerError()';
}


}




/// @nodoc


class _ServiceUnavailable<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _ServiceUnavailable(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.serviceUnavailable'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServiceUnavailable<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.serviceUnavailable()';
}


}




/// @nodoc


class _UnknownError<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _UnknownError(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.unknownError'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UnknownError<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.unknownError()';
}


}




/// @nodoc


class _NoConnection<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _NoConnection(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.noConnection'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NoConnection<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.noConnection()';
}


}




/// @nodoc


class _ConnectionTimeout<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _ConnectionTimeout(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.connectionTimeout'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConnectionTimeout<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.connectionTimeout()';
}


}




/// @nodoc


class _StatusNotHandled<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _StatusNotHandled(this.response): super._();
  

 final  ErrorResponse response;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatusNotHandledCopyWith<T, _StatusNotHandled<T>> get copyWith => __$StatusNotHandledCopyWithImpl<T, _StatusNotHandled<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.statusNotHandled'))
    ..add(DiagnosticsProperty('response', response));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatusNotHandled<T>&&(identical(other.response, response) || other.response == response));
}


@override
int get hashCode {
    return Object.hash(runtimeType,response);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.statusNotHandled(response: $response)';
}


}

/// @nodoc
abstract mixin class _$StatusNotHandledCopyWith<T,$Res> implements $RemoteResponseCopyWith<T, $Res> {
  factory _$StatusNotHandledCopyWith(_StatusNotHandled<T> value, $Res Function(_StatusNotHandled<T>) _then) = __$StatusNotHandledCopyWithImpl;
@useResult
$Res call({
 ErrorResponse response
});


$ErrorResponseCopyWith<$Res> get response;

}
/// @nodoc
class __$StatusNotHandledCopyWithImpl<T,$Res>
    implements _$StatusNotHandledCopyWith<T, $Res> {
  __$StatusNotHandledCopyWithImpl(this._self, this._then);

  final _StatusNotHandled<T> _self;
  final $Res Function(_StatusNotHandled<T>) _then;

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? response = null,}) {
  return _then(_StatusNotHandled<T>(
null == response ? _self.response : response // ignore: cast_nullable_to_non_nullable
as ErrorResponse,
  ));
}

/// Create a copy of RemoteResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ErrorResponseCopyWith<$Res> get response {
  
  return $ErrorResponseCopyWith<$Res>(_self.response, (value) {
    return _then(_self.copyWith(response: value));
  });
}
}

/// @nodoc


class _ParsingError<T> extends RemoteResponse<T> with DiagnosticableTreeMixin {
  const _ParsingError(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'RemoteResponse<$T>.parsingError'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ParsingError<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'RemoteResponse<$T>.parsingError()';
}


}




// dart format on
