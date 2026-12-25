// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'audio_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AudioState {

 List<Verse> get queue; int get index; int? get page; Verse? get continuationAfter; bool get repeat; double get speed; Playback get status; bool get saving; int? get word; Recording? get saved; Recording? get recording; Failure? get error;
/// Create a copy of AudioState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AudioStateCopyWith<AudioState> get copyWith => _$AudioStateCopyWithImpl<AudioState>(this as AudioState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AudioState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AudioState&&const DeepCollectionEquality().equals(other.queue, _this.queue)&&(identical(other.index, _this.index) || other.index == _this.index)&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.continuationAfter, _this.continuationAfter) || other.continuationAfter == _this.continuationAfter)&&(identical(other.repeat, _this.repeat) || other.repeat == _this.repeat)&&(identical(other.speed, _this.speed) || other.speed == _this.speed)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.saving, _this.saving) || other.saving == _this.saving)&&(identical(other.word, _this.word) || other.word == _this.word)&&(identical(other.saved, _this.saved) || other.saved == _this.saved)&&(identical(other.recording, _this.recording) || other.recording == _this.recording)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as AudioState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.queue),_this.index,_this.page,_this.continuationAfter,_this.repeat,_this.speed,_this.status,_this.saving,_this.word,_this.saved,_this.recording,_this.error);
}

@override
String toString() {
  final _this = this as AudioState;
  return 'AudioState(queue: ${_this.queue}, index: ${_this.index}, page: ${_this.page}, continuationAfter: ${_this.continuationAfter}, repeat: ${_this.repeat}, speed: ${_this.speed}, status: ${_this.status}, saving: ${_this.saving}, word: ${_this.word}, saved: ${_this.saved}, recording: ${_this.recording}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $AudioStateCopyWith<$Res>  {
  factory $AudioStateCopyWith(AudioState value, $Res Function(AudioState) _then) = _$AudioStateCopyWithImpl;
@useResult
$Res call({
 List<Verse> queue, int index, int? page, Verse? continuationAfter, bool repeat, double speed, Playback status, bool saving, int? word, Recording? saved, Recording? recording, Failure? error
});




}
/// @nodoc
class _$AudioStateCopyWithImpl<$Res>
    implements $AudioStateCopyWith<$Res> {
  _$AudioStateCopyWithImpl(this._self, this._then);

  final AudioState _self;
  final $Res Function(AudioState) _then;

/// Create a copy of AudioState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? queue = null,Object? index = null,Object? page = freezed,Object? continuationAfter = freezed,Object? repeat = null,Object? speed = null,Object? status = null,Object? saving = null,Object? word = freezed,Object? saved = freezed,Object? recording = freezed,Object? error = freezed,}) {
  return _then(AudioState(
queue: null == queue ? _self.queue : queue // ignore: cast_nullable_to_non_nullable
as List<Verse>,index: null == index ? _self.index : index // ignore: cast_nullable_to_non_nullable
as int,page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,continuationAfter: freezed == continuationAfter ? _self.continuationAfter : continuationAfter // ignore: cast_nullable_to_non_nullable
as Verse?,repeat: null == repeat ? _self.repeat : repeat // ignore: cast_nullable_to_non_nullable
as bool,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Playback,saving: null == saving ? _self.saving : saving // ignore: cast_nullable_to_non_nullable
as bool,word: freezed == word ? _self.word : word // ignore: cast_nullable_to_non_nullable
as int?,saved: freezed == saved ? _self.saved : saved // ignore: cast_nullable_to_non_nullable
as Recording?,recording: freezed == recording ? _self.recording : recording // ignore: cast_nullable_to_non_nullable
as Recording?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

}


/// Adds pattern-matching-related methods to [AudioState].
extension AudioStatePatterns on AudioState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AudioState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AudioState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AudioState value)  $default,){
final _that = this;
switch (_that) {
case _AudioState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AudioState value)?  $default,){
final _that = this;
switch (_that) {
case _AudioState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Verse> queue,  int index,  int? page,  Verse? continuationAfter,  bool repeat,  double speed,  Playback status,  bool saving,  int? word,  Recording? saved,  Recording? recording,  Failure? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AudioState() when $default != null:
return $default(_that.queue,_that.index,_that.page,_that.continuationAfter,_that.repeat,_that.speed,_that.status,_that.saving,_that.word,_that.saved,_that.recording,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Verse> queue,  int index,  int? page,  Verse? continuationAfter,  bool repeat,  double speed,  Playback status,  bool saving,  int? word,  Recording? saved,  Recording? recording,  Failure? error)  $default,) {final _that = this;
switch (_that) {
case _AudioState():
return $default(_that.queue,_that.index,_that.page,_that.continuationAfter,_that.repeat,_that.speed,_that.status,_that.saving,_that.word,_that.saved,_that.recording,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Verse> queue,  int index,  int? page,  Verse? continuationAfter,  bool repeat,  double speed,  Playback status,  bool saving,  int? word,  Recording? saved,  Recording? recording,  Failure? error)?  $default,) {final _that = this;
switch (_that) {
case _AudioState() when $default != null:
return $default(_that.queue,_that.index,_that.page,_that.continuationAfter,_that.repeat,_that.speed,_that.status,_that.saving,_that.word,_that.saved,_that.recording,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _AudioState extends AudioState {
  const _AudioState({ List<Verse> queue = const [], this.index = 0, this.page, this.continuationAfter, this.repeat = false, this.speed = 1.0, this.status = Playback.idle, this.saving = false, this.word, this.saved, this.recording, this.error}): _queue = queue,super._();
  

 final  List<Verse> _queue;
@override@JsonKey() List<Verse> get queue {
  if (_queue is EqualUnmodifiableListView) return _queue;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queue);
}

@override@JsonKey() final  int index;
@override final  int? page;
@override final  Verse? continuationAfter;
@override@JsonKey() final  bool repeat;
@override@JsonKey() final  double speed;
@override@JsonKey() final  Playback status;
@override@JsonKey() final  bool saving;
@override final  int? word;
@override final  Recording? saved;
@override final  Recording? recording;
@override final  Failure? error;

/// Create a copy of AudioState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AudioStateCopyWith<_AudioState> get copyWith => __$AudioStateCopyWithImpl<_AudioState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AudioState&&const DeepCollectionEquality().equals(other.queue, _queue)&&(identical(other.index, index) || other.index == index)&&(identical(other.page, page) || other.page == page)&&(identical(other.continuationAfter, continuationAfter) || other.continuationAfter == continuationAfter)&&(identical(other.repeat, repeat) || other.repeat == repeat)&&(identical(other.speed, speed) || other.speed == speed)&&(identical(other.status, status) || other.status == status)&&(identical(other.saving, saving) || other.saving == saving)&&(identical(other.word, word) || other.word == word)&&(identical(other.saved, saved) || other.saved == saved)&&(identical(other.recording, recording) || other.recording == recording)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_queue),index,page,continuationAfter,repeat,speed,status,saving,word,saved,recording,error);
}

@override
String toString() {
    return 'AudioState(queue: $queue, index: $index, page: $page, continuationAfter: $continuationAfter, repeat: $repeat, speed: $speed, status: $status, saving: $saving, word: $word, saved: $saved, recording: $recording, error: $error)';
}


}

/// @nodoc
abstract mixin class _$AudioStateCopyWith<$Res> implements $AudioStateCopyWith<$Res> {
  factory _$AudioStateCopyWith(_AudioState value, $Res Function(_AudioState) _then) = __$AudioStateCopyWithImpl;
@override @useResult
$Res call({
 List<Verse> queue, int index, int? page, Verse? continuationAfter, bool repeat, double speed, Playback status, bool saving, int? word, Recording? saved, Recording? recording, Failure? error
});




}
/// @nodoc
class __$AudioStateCopyWithImpl<$Res>
    implements _$AudioStateCopyWith<$Res> {
  __$AudioStateCopyWithImpl(this._self, this._then);

  final _AudioState _self;
  final $Res Function(_AudioState) _then;

/// Create a copy of AudioState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? queue = null,Object? index = null,Object? page = freezed,Object? continuationAfter = freezed,Object? repeat = null,Object? speed = null,Object? status = null,Object? saving = null,Object? word = freezed,Object? saved = freezed,Object? recording = freezed,Object? error = freezed,}) {
  return _then(_AudioState(
queue: null == queue ? _self._queue : queue // ignore: cast_nullable_to_non_nullable
as List<Verse>,index: null == index ? _self.index : index // ignore: cast_nullable_to_non_nullable
as int,page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,continuationAfter: freezed == continuationAfter ? _self.continuationAfter : continuationAfter // ignore: cast_nullable_to_non_nullable
as Verse?,repeat: null == repeat ? _self.repeat : repeat // ignore: cast_nullable_to_non_nullable
as bool,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Playback,saving: null == saving ? _self.saving : saving // ignore: cast_nullable_to_non_nullable
as bool,word: freezed == word ? _self.word : word // ignore: cast_nullable_to_non_nullable
as int?,saved: freezed == saved ? _self.saved : saved // ignore: cast_nullable_to_non_nullable
as Recording?,recording: freezed == recording ? _self.recording : recording // ignore: cast_nullable_to_non_nullable
as Recording?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}


}

// dart format on
