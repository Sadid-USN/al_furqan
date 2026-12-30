// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reader_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReaderState {

 Position get position; Preparation? get preparation; ({int page, Verse ref,})? get focus; bool get ready; bool get panels; Edition? get parallelEdition; Map<Verse, List<Word>> get arabic; bool get flipping; bool get pinned; bool get storageError; Map<int, Leaf> get pages; Map<int, Failure> get errors; List<Chapter> get chapters; List<Edition> get editions; List<Edition> get downloaded; List<Voice> get voices; String get query; Menu? get menu; bool get browsing; Failure? get menuError; List<Entry>? get entries; Failure? get reverseError;
/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReaderStateCopyWith<ReaderState> get copyWith => _$ReaderStateCopyWithImpl<ReaderState>(this as ReaderState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReaderState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReaderState&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.preparation, _this.preparation) || other.preparation == _this.preparation)&&(identical(other.focus, _this.focus) || other.focus == _this.focus)&&(identical(other.ready, _this.ready) || other.ready == _this.ready)&&(identical(other.panels, _this.panels) || other.panels == _this.panels)&&(identical(other.parallelEdition, _this.parallelEdition) || other.parallelEdition == _this.parallelEdition)&&const DeepCollectionEquality().equals(other.arabic, _this.arabic)&&(identical(other.flipping, _this.flipping) || other.flipping == _this.flipping)&&(identical(other.pinned, _this.pinned) || other.pinned == _this.pinned)&&(identical(other.storageError, _this.storageError) || other.storageError == _this.storageError)&&const DeepCollectionEquality().equals(other.pages, _this.pages)&&const DeepCollectionEquality().equals(other.errors, _this.errors)&&const DeepCollectionEquality().equals(other.chapters, _this.chapters)&&const DeepCollectionEquality().equals(other.editions, _this.editions)&&const DeepCollectionEquality().equals(other.downloaded, _this.downloaded)&&const DeepCollectionEquality().equals(other.voices, _this.voices)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.menu, _this.menu) || other.menu == _this.menu)&&(identical(other.browsing, _this.browsing) || other.browsing == _this.browsing)&&(identical(other.menuError, _this.menuError) || other.menuError == _this.menuError)&&const DeepCollectionEquality().equals(other.entries, _this.entries)&&(identical(other.reverseError, _this.reverseError) || other.reverseError == _this.reverseError));
}


@override
int get hashCode {
  final _this = this as ReaderState;
  return Object.hashAll([runtimeType,_this.position,_this.preparation,_this.focus,_this.ready,_this.panels,_this.parallelEdition,const DeepCollectionEquality().hash(_this.arabic),_this.flipping,_this.pinned,_this.storageError,const DeepCollectionEquality().hash(_this.pages),const DeepCollectionEquality().hash(_this.errors),const DeepCollectionEquality().hash(_this.chapters),const DeepCollectionEquality().hash(_this.editions),const DeepCollectionEquality().hash(_this.downloaded),const DeepCollectionEquality().hash(_this.voices),_this.query,_this.menu,_this.browsing,_this.menuError,const DeepCollectionEquality().hash(_this.entries),_this.reverseError]);
}

@override
String toString() {
  final _this = this as ReaderState;
  return 'ReaderState(position: ${_this.position}, preparation: ${_this.preparation}, focus: ${_this.focus}, ready: ${_this.ready}, panels: ${_this.panels}, parallelEdition: ${_this.parallelEdition}, arabic: ${_this.arabic}, flipping: ${_this.flipping}, pinned: ${_this.pinned}, storageError: ${_this.storageError}, pages: ${_this.pages}, errors: ${_this.errors}, chapters: ${_this.chapters}, editions: ${_this.editions}, downloaded: ${_this.downloaded}, voices: ${_this.voices}, query: ${_this.query}, menu: ${_this.menu}, browsing: ${_this.browsing}, menuError: ${_this.menuError}, entries: ${_this.entries}, reverseError: ${_this.reverseError})';
}


}

/// @nodoc
abstract mixin class $ReaderStateCopyWith<$Res>  {
  factory $ReaderStateCopyWith(ReaderState value, $Res Function(ReaderState) _then) = _$ReaderStateCopyWithImpl;
@useResult
$Res call({
 Position position, Preparation? preparation, ({int page, Verse ref,})? focus, bool ready, bool panels, Edition? parallelEdition, Map<Verse, List<Word>> arabic, bool flipping, bool pinned, bool storageError, Map<int, Leaf> pages, Map<int, Failure> errors, List<Chapter> chapters, List<Edition> editions, List<Edition> downloaded, List<Voice> voices, String query, Menu? menu, bool browsing, Failure? menuError, List<Entry>? entries, Failure? reverseError
});


$PositionCopyWith<$Res> get position;

}
/// @nodoc
class _$ReaderStateCopyWithImpl<$Res>
    implements $ReaderStateCopyWith<$Res> {
  _$ReaderStateCopyWithImpl(this._self, this._then);

  final ReaderState _self;
  final $Res Function(ReaderState) _then;

/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? position = null,Object? preparation = freezed,Object? focus = freezed,Object? ready = null,Object? panels = null,Object? parallelEdition = freezed,Object? arabic = null,Object? flipping = null,Object? pinned = null,Object? storageError = null,Object? pages = null,Object? errors = null,Object? chapters = null,Object? editions = null,Object? downloaded = null,Object? voices = null,Object? query = null,Object? menu = freezed,Object? browsing = null,Object? menuError = freezed,Object? entries = freezed,Object? reverseError = freezed,}) {
  return _then(ReaderState(
position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,preparation: freezed == preparation ? _self.preparation : preparation // ignore: cast_nullable_to_non_nullable
as Preparation?,focus: freezed == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as ({int page, Verse ref,})?,ready: null == ready ? _self.ready : ready // ignore: cast_nullable_to_non_nullable
as bool,panels: null == panels ? _self.panels : panels // ignore: cast_nullable_to_non_nullable
as bool,parallelEdition: freezed == parallelEdition ? _self.parallelEdition : parallelEdition // ignore: cast_nullable_to_non_nullable
as Edition?,arabic: null == arabic ? _self.arabic : arabic // ignore: cast_nullable_to_non_nullable
as Map<Verse, List<Word>>,flipping: null == flipping ? _self.flipping : flipping // ignore: cast_nullable_to_non_nullable
as bool,pinned: null == pinned ? _self.pinned : pinned // ignore: cast_nullable_to_non_nullable
as bool,storageError: null == storageError ? _self.storageError : storageError // ignore: cast_nullable_to_non_nullable
as bool,pages: null == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as Map<int, Leaf>,errors: null == errors ? _self.errors : errors // ignore: cast_nullable_to_non_nullable
as Map<int, Failure>,chapters: null == chapters ? _self.chapters : chapters // ignore: cast_nullable_to_non_nullable
as List<Chapter>,editions: null == editions ? _self.editions : editions // ignore: cast_nullable_to_non_nullable
as List<Edition>,downloaded: null == downloaded ? _self.downloaded : downloaded // ignore: cast_nullable_to_non_nullable
as List<Edition>,voices: null == voices ? _self.voices : voices // ignore: cast_nullable_to_non_nullable
as List<Voice>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,menu: freezed == menu ? _self.menu : menu // ignore: cast_nullable_to_non_nullable
as Menu?,browsing: null == browsing ? _self.browsing : browsing // ignore: cast_nullable_to_non_nullable
as bool,menuError: freezed == menuError ? _self.menuError : menuError // ignore: cast_nullable_to_non_nullable
as Failure?,entries: freezed == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<Entry>?,reverseError: freezed == reverseError ? _self.reverseError : reverseError // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}
/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PositionCopyWith<$Res> get position {
  
  return $PositionCopyWith<$Res>(_self.position, (value) {
    return _then(_self.copyWith(position: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReaderState].
extension ReaderStatePatterns on ReaderState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReaderState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReaderState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReaderState value)  $default,){
final _that = this;
switch (_that) {
case _ReaderState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReaderState value)?  $default,){
final _that = this;
switch (_that) {
case _ReaderState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Position position,  Preparation? preparation,  ({int page, Verse ref,})? focus,  bool ready,  bool panels,  Edition? parallelEdition,  Map<Verse, List<Word>> arabic,  bool flipping,  bool pinned,  bool storageError,  Map<int, Leaf> pages,  Map<int, Failure> errors,  List<Chapter> chapters,  List<Edition> editions,  List<Edition> downloaded,  List<Voice> voices,  String query,  Menu? menu,  bool browsing,  Failure? menuError,  List<Entry>? entries,  Failure? reverseError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReaderState() when $default != null:
return $default(_that.position,_that.preparation,_that.focus,_that.ready,_that.panels,_that.parallelEdition,_that.arabic,_that.flipping,_that.pinned,_that.storageError,_that.pages,_that.errors,_that.chapters,_that.editions,_that.downloaded,_that.voices,_that.query,_that.menu,_that.browsing,_that.menuError,_that.entries,_that.reverseError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Position position,  Preparation? preparation,  ({int page, Verse ref,})? focus,  bool ready,  bool panels,  Edition? parallelEdition,  Map<Verse, List<Word>> arabic,  bool flipping,  bool pinned,  bool storageError,  Map<int, Leaf> pages,  Map<int, Failure> errors,  List<Chapter> chapters,  List<Edition> editions,  List<Edition> downloaded,  List<Voice> voices,  String query,  Menu? menu,  bool browsing,  Failure? menuError,  List<Entry>? entries,  Failure? reverseError)  $default,) {final _that = this;
switch (_that) {
case _ReaderState():
return $default(_that.position,_that.preparation,_that.focus,_that.ready,_that.panels,_that.parallelEdition,_that.arabic,_that.flipping,_that.pinned,_that.storageError,_that.pages,_that.errors,_that.chapters,_that.editions,_that.downloaded,_that.voices,_that.query,_that.menu,_that.browsing,_that.menuError,_that.entries,_that.reverseError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Position position,  Preparation? preparation,  ({int page, Verse ref,})? focus,  bool ready,  bool panels,  Edition? parallelEdition,  Map<Verse, List<Word>> arabic,  bool flipping,  bool pinned,  bool storageError,  Map<int, Leaf> pages,  Map<int, Failure> errors,  List<Chapter> chapters,  List<Edition> editions,  List<Edition> downloaded,  List<Voice> voices,  String query,  Menu? menu,  bool browsing,  Failure? menuError,  List<Entry>? entries,  Failure? reverseError)?  $default,) {final _that = this;
switch (_that) {
case _ReaderState() when $default != null:
return $default(_that.position,_that.preparation,_that.focus,_that.ready,_that.panels,_that.parallelEdition,_that.arabic,_that.flipping,_that.pinned,_that.storageError,_that.pages,_that.errors,_that.chapters,_that.editions,_that.downloaded,_that.voices,_that.query,_that.menu,_that.browsing,_that.menuError,_that.entries,_that.reverseError);case _:
  return null;

}
}

}

/// @nodoc


class _ReaderState extends ReaderState {
  const _ReaderState({this.position = const Position(), this.preparation, this.focus, this.ready = false, this.panels = false, this.parallelEdition,  Map<Verse, List<Word>> arabic = const {}, this.flipping = false, this.pinned = false, this.storageError = false,  Map<int, Leaf> pages = const {},  Map<int, Failure> errors = const {},  List<Chapter> chapters = const [],  List<Edition> editions = const [],  List<Edition> downloaded = const [],  List<Voice> voices = const [], this.query = '', this.menu, this.browsing = false, this.menuError,  List<Entry>? entries, this.reverseError}): _arabic = arabic,_pages = pages,_errors = errors,_chapters = chapters,_editions = editions,_downloaded = downloaded,_voices = voices,_entries = entries,super._();
  

@override@JsonKey() final  Position position;
@override final  Preparation? preparation;
@override final  ({int page, Verse ref,})? focus;
@override@JsonKey() final  bool ready;
@override@JsonKey() final  bool panels;
@override final  Edition? parallelEdition;
 final  Map<Verse, List<Word>> _arabic;
@override@JsonKey() Map<Verse, List<Word>> get arabic {
  if (_arabic is EqualUnmodifiableMapView) return _arabic;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_arabic);
}

@override@JsonKey() final  bool flipping;
@override@JsonKey() final  bool pinned;
@override@JsonKey() final  bool storageError;
 final  Map<int, Leaf> _pages;
@override@JsonKey() Map<int, Leaf> get pages {
  if (_pages is EqualUnmodifiableMapView) return _pages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_pages);
}

 final  Map<int, Failure> _errors;
@override@JsonKey() Map<int, Failure> get errors {
  if (_errors is EqualUnmodifiableMapView) return _errors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_errors);
}

 final  List<Chapter> _chapters;
@override@JsonKey() List<Chapter> get chapters {
  if (_chapters is EqualUnmodifiableListView) return _chapters;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_chapters);
}

 final  List<Edition> _editions;
@override@JsonKey() List<Edition> get editions {
  if (_editions is EqualUnmodifiableListView) return _editions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_editions);
}

 final  List<Edition> _downloaded;
@override@JsonKey() List<Edition> get downloaded {
  if (_downloaded is EqualUnmodifiableListView) return _downloaded;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_downloaded);
}

 final  List<Voice> _voices;
@override@JsonKey() List<Voice> get voices {
  if (_voices is EqualUnmodifiableListView) return _voices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_voices);
}

@override@JsonKey() final  String query;
@override final  Menu? menu;
@override@JsonKey() final  bool browsing;
@override final  Failure? menuError;
 final  List<Entry>? _entries;
@override List<Entry>? get entries {
  final value = _entries;
  if (value == null) return null;
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  Failure? reverseError;

/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReaderStateCopyWith<_ReaderState> get copyWith => __$ReaderStateCopyWithImpl<_ReaderState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReaderState&&(identical(other.position, position) || other.position == position)&&(identical(other.preparation, preparation) || other.preparation == preparation)&&(identical(other.focus, focus) || other.focus == focus)&&(identical(other.ready, ready) || other.ready == ready)&&(identical(other.panels, panels) || other.panels == panels)&&(identical(other.parallelEdition, parallelEdition) || other.parallelEdition == parallelEdition)&&const DeepCollectionEquality().equals(other.arabic, _arabic)&&(identical(other.flipping, flipping) || other.flipping == flipping)&&(identical(other.pinned, pinned) || other.pinned == pinned)&&(identical(other.storageError, storageError) || other.storageError == storageError)&&const DeepCollectionEquality().equals(other.pages, _pages)&&const DeepCollectionEquality().equals(other.errors, _errors)&&const DeepCollectionEquality().equals(other.chapters, _chapters)&&const DeepCollectionEquality().equals(other.editions, _editions)&&const DeepCollectionEquality().equals(other.downloaded, _downloaded)&&const DeepCollectionEquality().equals(other.voices, _voices)&&(identical(other.query, query) || other.query == query)&&(identical(other.menu, menu) || other.menu == menu)&&(identical(other.browsing, browsing) || other.browsing == browsing)&&(identical(other.menuError, menuError) || other.menuError == menuError)&&const DeepCollectionEquality().equals(other.entries, _entries)&&(identical(other.reverseError, reverseError) || other.reverseError == reverseError));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,position,preparation,focus,ready,panels,parallelEdition,const DeepCollectionEquality().hash(_arabic),flipping,pinned,storageError,const DeepCollectionEquality().hash(_pages),const DeepCollectionEquality().hash(_errors),const DeepCollectionEquality().hash(_chapters),const DeepCollectionEquality().hash(_editions),const DeepCollectionEquality().hash(_downloaded),const DeepCollectionEquality().hash(_voices),query,menu,browsing,menuError,const DeepCollectionEquality().hash(_entries),reverseError]);
}

@override
String toString() {
    return 'ReaderState(position: $position, preparation: $preparation, focus: $focus, ready: $ready, panels: $panels, parallelEdition: $parallelEdition, arabic: $arabic, flipping: $flipping, pinned: $pinned, storageError: $storageError, pages: $pages, errors: $errors, chapters: $chapters, editions: $editions, downloaded: $downloaded, voices: $voices, query: $query, menu: $menu, browsing: $browsing, menuError: $menuError, entries: $entries, reverseError: $reverseError)';
}


}

/// @nodoc
abstract mixin class _$ReaderStateCopyWith<$Res> implements $ReaderStateCopyWith<$Res> {
  factory _$ReaderStateCopyWith(_ReaderState value, $Res Function(_ReaderState) _then) = __$ReaderStateCopyWithImpl;
@override @useResult
$Res call({
 Position position, Preparation? preparation, ({int page, Verse ref,})? focus, bool ready, bool panels, Edition? parallelEdition, Map<Verse, List<Word>> arabic, bool flipping, bool pinned, bool storageError, Map<int, Leaf> pages, Map<int, Failure> errors, List<Chapter> chapters, List<Edition> editions, List<Edition> downloaded, List<Voice> voices, String query, Menu? menu, bool browsing, Failure? menuError, List<Entry>? entries, Failure? reverseError
});


@override $PositionCopyWith<$Res> get position;

}
/// @nodoc
class __$ReaderStateCopyWithImpl<$Res>
    implements _$ReaderStateCopyWith<$Res> {
  __$ReaderStateCopyWithImpl(this._self, this._then);

  final _ReaderState _self;
  final $Res Function(_ReaderState) _then;

/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? position = null,Object? preparation = freezed,Object? focus = freezed,Object? ready = null,Object? panels = null,Object? parallelEdition = freezed,Object? arabic = null,Object? flipping = null,Object? pinned = null,Object? storageError = null,Object? pages = null,Object? errors = null,Object? chapters = null,Object? editions = null,Object? downloaded = null,Object? voices = null,Object? query = null,Object? menu = freezed,Object? browsing = null,Object? menuError = freezed,Object? entries = freezed,Object? reverseError = freezed,}) {
  return _then(_ReaderState(
position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,preparation: freezed == preparation ? _self.preparation : preparation // ignore: cast_nullable_to_non_nullable
as Preparation?,focus: freezed == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as ({int page, Verse ref,})?,ready: null == ready ? _self.ready : ready // ignore: cast_nullable_to_non_nullable
as bool,panels: null == panels ? _self.panels : panels // ignore: cast_nullable_to_non_nullable
as bool,parallelEdition: freezed == parallelEdition ? _self.parallelEdition : parallelEdition // ignore: cast_nullable_to_non_nullable
as Edition?,arabic: null == arabic ? _self._arabic : arabic // ignore: cast_nullable_to_non_nullable
as Map<Verse, List<Word>>,flipping: null == flipping ? _self.flipping : flipping // ignore: cast_nullable_to_non_nullable
as bool,pinned: null == pinned ? _self.pinned : pinned // ignore: cast_nullable_to_non_nullable
as bool,storageError: null == storageError ? _self.storageError : storageError // ignore: cast_nullable_to_non_nullable
as bool,pages: null == pages ? _self._pages : pages // ignore: cast_nullable_to_non_nullable
as Map<int, Leaf>,errors: null == errors ? _self._errors : errors // ignore: cast_nullable_to_non_nullable
as Map<int, Failure>,chapters: null == chapters ? _self._chapters : chapters // ignore: cast_nullable_to_non_nullable
as List<Chapter>,editions: null == editions ? _self._editions : editions // ignore: cast_nullable_to_non_nullable
as List<Edition>,downloaded: null == downloaded ? _self._downloaded : downloaded // ignore: cast_nullable_to_non_nullable
as List<Edition>,voices: null == voices ? _self._voices : voices // ignore: cast_nullable_to_non_nullable
as List<Voice>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,menu: freezed == menu ? _self.menu : menu // ignore: cast_nullable_to_non_nullable
as Menu?,browsing: null == browsing ? _self.browsing : browsing // ignore: cast_nullable_to_non_nullable
as bool,menuError: freezed == menuError ? _self.menuError : menuError // ignore: cast_nullable_to_non_nullable
as Failure?,entries: freezed == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<Entry>?,reverseError: freezed == reverseError ? _self.reverseError : reverseError // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

/// Create a copy of ReaderState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PositionCopyWith<$Res> get position {
  
  return $PositionCopyWith<$Res>(_self.position, (value) {
    return _then(_self.copyWith(position: value));
  });
}
}

// dart format on
