// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reading_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReadingPlan {

/// Ключ прогресса плана в хранилище: менять нельзя, иначе юзер потеряет
/// место чтения.
 String get id;/// Название в оглавлении и для скринридера: «Закон Божий. Молитвы».
 String get title;/// Короткое название в плашке читалки: «Закон Божий · Глава №3».
 String get shortTitle;/// Как называется единица плана: «Тема» у курса, «Глава» у книги.
 String get unit;/// Названия тем по порядку: индекс 0 — тема 1.
 List<String> get topicTitles;/// Название на плитке главной, если оно короче [title]: у части книги
/// только название части, а «Закон Божий» стоит подписью над ним.
 String? get tileTitle;/// Номера страниц глав книги на Азбуке, по одному на тему. Пусто у курса:
/// его темы лежат на страницах дня.
 List<int> get bookPages;
/// Create a copy of ReadingPlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadingPlanCopyWith<ReadingPlan> get copyWith => _$ReadingPlanCopyWithImpl<ReadingPlan>(this as ReadingPlan, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadingPlan&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.shortTitle, shortTitle) || other.shortTitle == shortTitle)&&(identical(other.unit, unit) || other.unit == unit)&&const DeepCollectionEquality().equals(other.topicTitles, topicTitles)&&(identical(other.tileTitle, tileTitle) || other.tileTitle == tileTitle)&&const DeepCollectionEquality().equals(other.bookPages, bookPages));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,shortTitle,unit,const DeepCollectionEquality().hash(topicTitles),tileTitle,const DeepCollectionEquality().hash(bookPages));

@override
String toString() {
  return 'ReadingPlan(id: $id, title: $title, shortTitle: $shortTitle, unit: $unit, topicTitles: $topicTitles, tileTitle: $tileTitle, bookPages: $bookPages)';
}


}

/// @nodoc
abstract mixin class $ReadingPlanCopyWith<$Res>  {
  factory $ReadingPlanCopyWith(ReadingPlan value, $Res Function(ReadingPlan) _then) = _$ReadingPlanCopyWithImpl;
@useResult
$Res call({
 String id, String title, String shortTitle, String unit, List<String> topicTitles, String? tileTitle, List<int> bookPages
});




}
/// @nodoc
class _$ReadingPlanCopyWithImpl<$Res>
    implements $ReadingPlanCopyWith<$Res> {
  _$ReadingPlanCopyWithImpl(this._self, this._then);

  final ReadingPlan _self;
  final $Res Function(ReadingPlan) _then;

/// Create a copy of ReadingPlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? shortTitle = null,Object? unit = null,Object? topicTitles = null,Object? tileTitle = freezed,Object? bookPages = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,shortTitle: null == shortTitle ? _self.shortTitle : shortTitle // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,topicTitles: null == topicTitles ? _self.topicTitles : topicTitles // ignore: cast_nullable_to_non_nullable
as List<String>,tileTitle: freezed == tileTitle ? _self.tileTitle : tileTitle // ignore: cast_nullable_to_non_nullable
as String?,bookPages: null == bookPages ? _self.bookPages : bookPages // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [ReadingPlan].
extension ReadingPlanPatterns on ReadingPlan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReadingPlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReadingPlan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReadingPlan value)  $default,){
final _that = this;
switch (_that) {
case _ReadingPlan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReadingPlan value)?  $default,){
final _that = this;
switch (_that) {
case _ReadingPlan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String shortTitle,  String unit,  List<String> topicTitles,  String? tileTitle,  List<int> bookPages)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReadingPlan() when $default != null:
return $default(_that.id,_that.title,_that.shortTitle,_that.unit,_that.topicTitles,_that.tileTitle,_that.bookPages);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String shortTitle,  String unit,  List<String> topicTitles,  String? tileTitle,  List<int> bookPages)  $default,) {final _that = this;
switch (_that) {
case _ReadingPlan():
return $default(_that.id,_that.title,_that.shortTitle,_that.unit,_that.topicTitles,_that.tileTitle,_that.bookPages);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String shortTitle,  String unit,  List<String> topicTitles,  String? tileTitle,  List<int> bookPages)?  $default,) {final _that = this;
switch (_that) {
case _ReadingPlan() when $default != null:
return $default(_that.id,_that.title,_that.shortTitle,_that.unit,_that.topicTitles,_that.tileTitle,_that.bookPages);case _:
  return null;

}
}

}

/// @nodoc


class _ReadingPlan extends ReadingPlan {
  const _ReadingPlan({required this.id, required this.title, required this.shortTitle, required this.unit, required final  List<String> topicTitles, this.tileTitle, final  List<int> bookPages = const <int>[]}): _topicTitles = topicTitles,_bookPages = bookPages,super._();
  

/// Ключ прогресса плана в хранилище: менять нельзя, иначе юзер потеряет
/// место чтения.
@override final  String id;
/// Название в оглавлении и для скринридера: «Закон Божий. Молитвы».
@override final  String title;
/// Короткое название в плашке читалки: «Закон Божий · Глава №3».
@override final  String shortTitle;
/// Как называется единица плана: «Тема» у курса, «Глава» у книги.
@override final  String unit;
/// Названия тем по порядку: индекс 0 — тема 1.
 final  List<String> _topicTitles;
/// Названия тем по порядку: индекс 0 — тема 1.
@override List<String> get topicTitles {
  if (_topicTitles is EqualUnmodifiableListView) return _topicTitles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topicTitles);
}

/// Название на плитке главной, если оно короче [title]: у части книги
/// только название части, а «Закон Божий» стоит подписью над ним.
@override final  String? tileTitle;
/// Номера страниц глав книги на Азбуке, по одному на тему. Пусто у курса:
/// его темы лежат на страницах дня.
 final  List<int> _bookPages;
/// Номера страниц глав книги на Азбуке, по одному на тему. Пусто у курса:
/// его темы лежат на страницах дня.
@override@JsonKey() List<int> get bookPages {
  if (_bookPages is EqualUnmodifiableListView) return _bookPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bookPages);
}


/// Create a copy of ReadingPlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReadingPlanCopyWith<_ReadingPlan> get copyWith => __$ReadingPlanCopyWithImpl<_ReadingPlan>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReadingPlan&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.shortTitle, shortTitle) || other.shortTitle == shortTitle)&&(identical(other.unit, unit) || other.unit == unit)&&const DeepCollectionEquality().equals(other._topicTitles, _topicTitles)&&(identical(other.tileTitle, tileTitle) || other.tileTitle == tileTitle)&&const DeepCollectionEquality().equals(other._bookPages, _bookPages));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,shortTitle,unit,const DeepCollectionEquality().hash(_topicTitles),tileTitle,const DeepCollectionEquality().hash(_bookPages));

@override
String toString() {
  return 'ReadingPlan(id: $id, title: $title, shortTitle: $shortTitle, unit: $unit, topicTitles: $topicTitles, tileTitle: $tileTitle, bookPages: $bookPages)';
}


}

/// @nodoc
abstract mixin class _$ReadingPlanCopyWith<$Res> implements $ReadingPlanCopyWith<$Res> {
  factory _$ReadingPlanCopyWith(_ReadingPlan value, $Res Function(_ReadingPlan) _then) = __$ReadingPlanCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String shortTitle, String unit, List<String> topicTitles, String? tileTitle, List<int> bookPages
});




}
/// @nodoc
class __$ReadingPlanCopyWithImpl<$Res>
    implements _$ReadingPlanCopyWith<$Res> {
  __$ReadingPlanCopyWithImpl(this._self, this._then);

  final _ReadingPlan _self;
  final $Res Function(_ReadingPlan) _then;

/// Create a copy of ReadingPlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? shortTitle = null,Object? unit = null,Object? topicTitles = null,Object? tileTitle = freezed,Object? bookPages = null,}) {
  return _then(_ReadingPlan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,shortTitle: null == shortTitle ? _self.shortTitle : shortTitle // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,topicTitles: null == topicTitles ? _self._topicTitles : topicTitles // ignore: cast_nullable_to_non_nullable
as List<String>,tileTitle: freezed == tileTitle ? _self.tileTitle : tileTitle // ignore: cast_nullable_to_non_nullable
as String?,bookPages: null == bookPages ? _self._bookPages : bookPages // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}

// dart format on
