// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reader.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Leaf {

 int get number; List<Word> get words; int get mushaf; Map<Word, List<TajweedRun>> get tajweed; List<int> get juz; List<int> get hizb; List<int> get rubElHizb; Map<int, int> get titles; Set<int> get centeredLines; Map<int, String> get openings;
/// Create a copy of Leaf
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LeafCopyWith<Leaf> get copyWith => _$LeafCopyWithImpl<Leaf>(this as Leaf, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Leaf;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Leaf&&(identical(other.number, _this.number) || other.number == _this.number)&&const DeepCollectionEquality().equals(other.words, _this.words)&&(identical(other.mushaf, _this.mushaf) || other.mushaf == _this.mushaf)&&const DeepCollectionEquality().equals(other.tajweed, _this.tajweed)&&const DeepCollectionEquality().equals(other.juz, _this.juz)&&const DeepCollectionEquality().equals(other.hizb, _this.hizb)&&const DeepCollectionEquality().equals(other.rubElHizb, _this.rubElHizb)&&const DeepCollectionEquality().equals(other.titles, _this.titles)&&const DeepCollectionEquality().equals(other.centeredLines, _this.centeredLines)&&const DeepCollectionEquality().equals(other.openings, _this.openings));
}


@override
int get hashCode {
  final _this = this as Leaf;
  return Object.hash(runtimeType,_this.number,const DeepCollectionEquality().hash(_this.words),_this.mushaf,const DeepCollectionEquality().hash(_this.tajweed),const DeepCollectionEquality().hash(_this.juz),const DeepCollectionEquality().hash(_this.hizb),const DeepCollectionEquality().hash(_this.rubElHizb),const DeepCollectionEquality().hash(_this.titles),const DeepCollectionEquality().hash(_this.centeredLines),const DeepCollectionEquality().hash(_this.openings));
}

@override
String toString() {
  final _this = this as Leaf;
  return 'Leaf(number: ${_this.number}, words: ${_this.words}, mushaf: ${_this.mushaf}, tajweed: ${_this.tajweed}, juz: ${_this.juz}, hizb: ${_this.hizb}, rubElHizb: ${_this.rubElHizb}, titles: ${_this.titles}, centeredLines: ${_this.centeredLines}, openings: ${_this.openings})';
}


}

/// @nodoc
abstract mixin class $LeafCopyWith<$Res>  {
  factory $LeafCopyWith(Leaf value, $Res Function(Leaf) _then) = _$LeafCopyWithImpl;
@useResult
$Res call({
 int number, List<Word> words, int mushaf, Map<Word, List<TajweedRun>> tajweed, List<int> juz, List<int> hizb, List<int> rubElHizb, Map<int, int> titles, Set<int> centeredLines, Map<int, String> openings
});




}
/// @nodoc
class _$LeafCopyWithImpl<$Res>
    implements $LeafCopyWith<$Res> {
  _$LeafCopyWithImpl(this._self, this._then);

  final Leaf _self;
  final $Res Function(Leaf) _then;

/// Create a copy of Leaf
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? words = null,Object? mushaf = null,Object? tajweed = null,Object? juz = null,Object? hizb = null,Object? rubElHizb = null,Object? titles = null,Object? centeredLines = null,Object? openings = null,}) {
  return _then(Leaf(
null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,null == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as List<Word>,mushaf: null == mushaf ? _self.mushaf : mushaf // ignore: cast_nullable_to_non_nullable
as int,tajweed: null == tajweed ? _self.tajweed : tajweed // ignore: cast_nullable_to_non_nullable
as Map<Word, List<TajweedRun>>,juz: null == juz ? _self.juz : juz // ignore: cast_nullable_to_non_nullable
as List<int>,hizb: null == hizb ? _self.hizb : hizb // ignore: cast_nullable_to_non_nullable
as List<int>,rubElHizb: null == rubElHizb ? _self.rubElHizb : rubElHizb // ignore: cast_nullable_to_non_nullable
as List<int>,titles: null == titles ? _self.titles : titles // ignore: cast_nullable_to_non_nullable
as Map<int, int>,centeredLines: null == centeredLines ? _self.centeredLines : centeredLines // ignore: cast_nullable_to_non_nullable
as Set<int>,openings: null == openings ? _self.openings : openings // ignore: cast_nullable_to_non_nullable
as Map<int, String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Leaf].
extension LeafPatterns on Leaf {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Leaf value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Leaf() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Leaf value)  $default,){
final _that = this;
switch (_that) {
case _Leaf():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Leaf value)?  $default,){
final _that = this;
switch (_that) {
case _Leaf() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int number,  List<Word> words,  int mushaf,  Map<Word, List<TajweedRun>> tajweed,  List<int> juz,  List<int> hizb,  List<int> rubElHizb,  Map<int, int> titles,  Set<int> centeredLines,  Map<int, String> openings)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Leaf() when $default != null:
return $default(_that.number,_that.words,_that.mushaf,_that.tajweed,_that.juz,_that.hizb,_that.rubElHizb,_that.titles,_that.centeredLines,_that.openings);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int number,  List<Word> words,  int mushaf,  Map<Word, List<TajweedRun>> tajweed,  List<int> juz,  List<int> hizb,  List<int> rubElHizb,  Map<int, int> titles,  Set<int> centeredLines,  Map<int, String> openings)  $default,) {final _that = this;
switch (_that) {
case _Leaf():
return $default(_that.number,_that.words,_that.mushaf,_that.tajweed,_that.juz,_that.hizb,_that.rubElHizb,_that.titles,_that.centeredLines,_that.openings);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int number,  List<Word> words,  int mushaf,  Map<Word, List<TajweedRun>> tajweed,  List<int> juz,  List<int> hizb,  List<int> rubElHizb,  Map<int, int> titles,  Set<int> centeredLines,  Map<int, String> openings)?  $default,) {final _that = this;
switch (_that) {
case _Leaf() when $default != null:
return $default(_that.number,_that.words,_that.mushaf,_that.tajweed,_that.juz,_that.hizb,_that.rubElHizb,_that.titles,_that.centeredLines,_that.openings);case _:
  return null;

}
}

}

/// @nodoc


class _Leaf extends Leaf {
  const _Leaf(this.number,  List<Word> words, {this.mushaf = Mushaf.id,  Map<Word, List<TajweedRun>> tajweed = const {},  List<int> juz = const [],  List<int> hizb = const [],  List<int> rubElHizb = const [],  Map<int, int> titles = const {},  Set<int> centeredLines = const {},  Map<int, String> openings = const {}}): _words = words,_tajweed = tajweed,_juz = juz,_hizb = hizb,_rubElHizb = rubElHizb,_titles = titles,_centeredLines = centeredLines,_openings = openings,super._();
  

@override final  int number;
 final  List<Word> _words;
@override List<Word> get words {
  if (_words is EqualUnmodifiableListView) return _words;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_words);
}

@override@JsonKey() final  int mushaf;
 final  Map<Word, List<TajweedRun>> _tajweed;
@override@JsonKey() Map<Word, List<TajweedRun>> get tajweed {
  if (_tajweed is EqualUnmodifiableMapView) return _tajweed;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_tajweed);
}

 final  List<int> _juz;
@override@JsonKey() List<int> get juz {
  if (_juz is EqualUnmodifiableListView) return _juz;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_juz);
}

 final  List<int> _hizb;
@override@JsonKey() List<int> get hizb {
  if (_hizb is EqualUnmodifiableListView) return _hizb;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hizb);
}

 final  List<int> _rubElHizb;
@override@JsonKey() List<int> get rubElHizb {
  if (_rubElHizb is EqualUnmodifiableListView) return _rubElHizb;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_rubElHizb);
}

 final  Map<int, int> _titles;
@override@JsonKey() Map<int, int> get titles {
  if (_titles is EqualUnmodifiableMapView) return _titles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_titles);
}

 final  Set<int> _centeredLines;
@override@JsonKey() Set<int> get centeredLines {
  if (_centeredLines is EqualUnmodifiableSetView) return _centeredLines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_centeredLines);
}

 final  Map<int, String> _openings;
@override@JsonKey() Map<int, String> get openings {
  if (_openings is EqualUnmodifiableMapView) return _openings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_openings);
}


/// Create a copy of Leaf
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LeafCopyWith<_Leaf> get copyWith => __$LeafCopyWithImpl<_Leaf>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Leaf&&(identical(other.number, number) || other.number == number)&&const DeepCollectionEquality().equals(other.words, _words)&&(identical(other.mushaf, mushaf) || other.mushaf == mushaf)&&const DeepCollectionEquality().equals(other.tajweed, _tajweed)&&const DeepCollectionEquality().equals(other.juz, _juz)&&const DeepCollectionEquality().equals(other.hizb, _hizb)&&const DeepCollectionEquality().equals(other.rubElHizb, _rubElHizb)&&const DeepCollectionEquality().equals(other.titles, _titles)&&const DeepCollectionEquality().equals(other.centeredLines, _centeredLines)&&const DeepCollectionEquality().equals(other.openings, _openings));
}


@override
int get hashCode {
    return Object.hash(runtimeType,number,const DeepCollectionEquality().hash(_words),mushaf,const DeepCollectionEquality().hash(_tajweed),const DeepCollectionEquality().hash(_juz),const DeepCollectionEquality().hash(_hizb),const DeepCollectionEquality().hash(_rubElHizb),const DeepCollectionEquality().hash(_titles),const DeepCollectionEquality().hash(_centeredLines),const DeepCollectionEquality().hash(_openings));
}

@override
String toString() {
    return 'Leaf(number: $number, words: $words, mushaf: $mushaf, tajweed: $tajweed, juz: $juz, hizb: $hizb, rubElHizb: $rubElHizb, titles: $titles, centeredLines: $centeredLines, openings: $openings)';
}


}

/// @nodoc
abstract mixin class _$LeafCopyWith<$Res> implements $LeafCopyWith<$Res> {
  factory _$LeafCopyWith(_Leaf value, $Res Function(_Leaf) _then) = __$LeafCopyWithImpl;
@override @useResult
$Res call({
 int number, List<Word> words, int mushaf, Map<Word, List<TajweedRun>> tajweed, List<int> juz, List<int> hizb, List<int> rubElHizb, Map<int, int> titles, Set<int> centeredLines, Map<int, String> openings
});




}
/// @nodoc
class __$LeafCopyWithImpl<$Res>
    implements _$LeafCopyWith<$Res> {
  __$LeafCopyWithImpl(this._self, this._then);

  final _Leaf _self;
  final $Res Function(_Leaf) _then;

/// Create a copy of Leaf
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? words = null,Object? mushaf = null,Object? tajweed = null,Object? juz = null,Object? hizb = null,Object? rubElHizb = null,Object? titles = null,Object? centeredLines = null,Object? openings = null,}) {
  return _then(_Leaf(
null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,null == words ? _self._words : words // ignore: cast_nullable_to_non_nullable
as List<Word>,mushaf: null == mushaf ? _self.mushaf : mushaf // ignore: cast_nullable_to_non_nullable
as int,tajweed: null == tajweed ? _self._tajweed : tajweed // ignore: cast_nullable_to_non_nullable
as Map<Word, List<TajweedRun>>,juz: null == juz ? _self._juz : juz // ignore: cast_nullable_to_non_nullable
as List<int>,hizb: null == hizb ? _self._hizb : hizb // ignore: cast_nullable_to_non_nullable
as List<int>,rubElHizb: null == rubElHizb ? _self._rubElHizb : rubElHizb // ignore: cast_nullable_to_non_nullable
as List<int>,titles: null == titles ? _self._titles : titles // ignore: cast_nullable_to_non_nullable
as Map<int, int>,centeredLines: null == centeredLines ? _self._centeredLines : centeredLines // ignore: cast_nullable_to_non_nullable
as Set<int>,openings: null == openings ? _self._openings : openings // ignore: cast_nullable_to_non_nullable
as Map<int, String>,
  ));
}


}

/// @nodoc
mixin _$Position {

 int get page; bool get back; bool get dark; bool get tajweed; bool get bluetoothResume; bool get informed; Set<int> get marks; Edition? get edition; Voice? get voice;
/// Create a copy of Position
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PositionCopyWith<Position> get copyWith => _$PositionCopyWithImpl<Position>(this as Position, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Position;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Position&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.back, _this.back) || other.back == _this.back)&&(identical(other.dark, _this.dark) || other.dark == _this.dark)&&(identical(other.tajweed, _this.tajweed) || other.tajweed == _this.tajweed)&&(identical(other.bluetoothResume, _this.bluetoothResume) || other.bluetoothResume == _this.bluetoothResume)&&(identical(other.informed, _this.informed) || other.informed == _this.informed)&&const DeepCollectionEquality().equals(other.marks, _this.marks)&&(identical(other.edition, _this.edition) || other.edition == _this.edition)&&(identical(other.voice, _this.voice) || other.voice == _this.voice));
}


@override
int get hashCode {
  final _this = this as Position;
  return Object.hash(runtimeType,_this.page,_this.back,_this.dark,_this.tajweed,_this.bluetoothResume,_this.informed,const DeepCollectionEquality().hash(_this.marks),_this.edition,_this.voice);
}

@override
String toString() {
  final _this = this as Position;
  return 'Position(page: ${_this.page}, back: ${_this.back}, dark: ${_this.dark}, tajweed: ${_this.tajweed}, bluetoothResume: ${_this.bluetoothResume}, informed: ${_this.informed}, marks: ${_this.marks}, edition: ${_this.edition}, voice: ${_this.voice})';
}


}

/// @nodoc
abstract mixin class $PositionCopyWith<$Res>  {
  factory $PositionCopyWith(Position value, $Res Function(Position) _then) = _$PositionCopyWithImpl;
@useResult
$Res call({
 int page, bool back, bool dark, bool tajweed, bool bluetoothResume, bool informed, Set<int> marks, Edition? edition, Voice? voice
});




}
/// @nodoc
class _$PositionCopyWithImpl<$Res>
    implements $PositionCopyWith<$Res> {
  _$PositionCopyWithImpl(this._self, this._then);

  final Position _self;
  final $Res Function(Position) _then;

/// Create a copy of Position
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? page = null,Object? back = null,Object? dark = null,Object? tajweed = null,Object? bluetoothResume = null,Object? informed = null,Object? marks = null,Object? edition = freezed,Object? voice = freezed,}) {
  return _then(Position(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,back: null == back ? _self.back : back // ignore: cast_nullable_to_non_nullable
as bool,dark: null == dark ? _self.dark : dark // ignore: cast_nullable_to_non_nullable
as bool,tajweed: null == tajweed ? _self.tajweed : tajweed // ignore: cast_nullable_to_non_nullable
as bool,bluetoothResume: null == bluetoothResume ? _self.bluetoothResume : bluetoothResume // ignore: cast_nullable_to_non_nullable
as bool,informed: null == informed ? _self.informed : informed // ignore: cast_nullable_to_non_nullable
as bool,marks: null == marks ? _self.marks : marks // ignore: cast_nullable_to_non_nullable
as Set<int>,edition: freezed == edition ? _self.edition : edition // ignore: cast_nullable_to_non_nullable
as Edition?,voice: freezed == voice ? _self.voice : voice // ignore: cast_nullable_to_non_nullable
as Voice?,
  ));
}

}


/// Adds pattern-matching-related methods to [Position].
extension PositionPatterns on Position {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Position value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Position() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Position value)  $default,){
final _that = this;
switch (_that) {
case _Position():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Position value)?  $default,){
final _that = this;
switch (_that) {
case _Position() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int page,  bool back,  bool dark,  bool tajweed,  bool bluetoothResume,  bool informed,  Set<int> marks,  Edition? edition,  Voice? voice)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Position() when $default != null:
return $default(_that.page,_that.back,_that.dark,_that.tajweed,_that.bluetoothResume,_that.informed,_that.marks,_that.edition,_that.voice);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int page,  bool back,  bool dark,  bool tajweed,  bool bluetoothResume,  bool informed,  Set<int> marks,  Edition? edition,  Voice? voice)  $default,) {final _that = this;
switch (_that) {
case _Position():
return $default(_that.page,_that.back,_that.dark,_that.tajweed,_that.bluetoothResume,_that.informed,_that.marks,_that.edition,_that.voice);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int page,  bool back,  bool dark,  bool tajweed,  bool bluetoothResume,  bool informed,  Set<int> marks,  Edition? edition,  Voice? voice)?  $default,) {final _that = this;
switch (_that) {
case _Position() when $default != null:
return $default(_that.page,_that.back,_that.dark,_that.tajweed,_that.bluetoothResume,_that.informed,_that.marks,_that.edition,_that.voice);case _:
  return null;

}
}

}

/// @nodoc


class _Position implements Position {
  const _Position({this.page = Mushaf.first, this.back = false, this.dark = false, this.tajweed = false, this.bluetoothResume = true, this.informed = false,  Set<int> marks = const <int>{}, this.edition, this.voice}): _marks = marks;
  

@override@JsonKey() final  int page;
@override@JsonKey() final  bool back;
@override@JsonKey() final  bool dark;
@override@JsonKey() final  bool tajweed;
@override@JsonKey() final  bool bluetoothResume;
@override@JsonKey() final  bool informed;
 final  Set<int> _marks;
@override@JsonKey() Set<int> get marks {
  if (_marks is EqualUnmodifiableSetView) return _marks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_marks);
}

@override final  Edition? edition;
@override final  Voice? voice;

/// Create a copy of Position
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PositionCopyWith<_Position> get copyWith => __$PositionCopyWithImpl<_Position>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Position&&(identical(other.page, page) || other.page == page)&&(identical(other.back, back) || other.back == back)&&(identical(other.dark, dark) || other.dark == dark)&&(identical(other.tajweed, tajweed) || other.tajweed == tajweed)&&(identical(other.bluetoothResume, bluetoothResume) || other.bluetoothResume == bluetoothResume)&&(identical(other.informed, informed) || other.informed == informed)&&const DeepCollectionEquality().equals(other.marks, _marks)&&(identical(other.edition, edition) || other.edition == edition)&&(identical(other.voice, voice) || other.voice == voice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page,back,dark,tajweed,bluetoothResume,informed,const DeepCollectionEquality().hash(_marks),edition,voice);
}

@override
String toString() {
    return 'Position(page: $page, back: $back, dark: $dark, tajweed: $tajweed, bluetoothResume: $bluetoothResume, informed: $informed, marks: $marks, edition: $edition, voice: $voice)';
}


}

/// @nodoc
abstract mixin class _$PositionCopyWith<$Res> implements $PositionCopyWith<$Res> {
  factory _$PositionCopyWith(_Position value, $Res Function(_Position) _then) = __$PositionCopyWithImpl;
@override @useResult
$Res call({
 int page, bool back, bool dark, bool tajweed, bool bluetoothResume, bool informed, Set<int> marks, Edition? edition, Voice? voice
});




}
/// @nodoc
class __$PositionCopyWithImpl<$Res>
    implements _$PositionCopyWith<$Res> {
  __$PositionCopyWithImpl(this._self, this._then);

  final _Position _self;
  final $Res Function(_Position) _then;

/// Create a copy of Position
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? page = null,Object? back = null,Object? dark = null,Object? tajweed = null,Object? bluetoothResume = null,Object? informed = null,Object? marks = null,Object? edition = freezed,Object? voice = freezed,}) {
  return _then(_Position(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,back: null == back ? _self.back : back // ignore: cast_nullable_to_non_nullable
as bool,dark: null == dark ? _self.dark : dark // ignore: cast_nullable_to_non_nullable
as bool,tajweed: null == tajweed ? _self.tajweed : tajweed // ignore: cast_nullable_to_non_nullable
as bool,bluetoothResume: null == bluetoothResume ? _self.bluetoothResume : bluetoothResume // ignore: cast_nullable_to_non_nullable
as bool,informed: null == informed ? _self.informed : informed // ignore: cast_nullable_to_non_nullable
as bool,marks: null == marks ? _self._marks : marks // ignore: cast_nullable_to_non_nullable
as Set<int>,edition: freezed == edition ? _self.edition : edition // ignore: cast_nullable_to_non_nullable
as Edition?,voice: freezed == voice ? _self.voice : voice // ignore: cast_nullable_to_non_nullable
as Voice?,
  ));
}


}

// dart format on
