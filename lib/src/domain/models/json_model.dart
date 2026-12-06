import 'package:collection/collection.dart';

/// Value equality and a readable toString derived from [toJson], so every
/// model gets them from one definition.
mixin JsonModel {
  Map<String, Object?> toJson();

  static const _equality = DeepCollectionEquality();

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is JsonModel &&
      _equality.equals(toJson(), other.toJson());

  @override
  int get hashCode => _equality.hash(toJson());

  @override
  String toString() => '$runtimeType${toJson()}';
}

/// Typed readers that fail loudly on malformed input instead of silently
/// coercing, so parsing bugs show up in tests.
extension JsonRead on Map<String, Object?> {
  String str(String key) => this[key] as String;
  String? strOrNull(String key) => this[key] as String?;
  int integer(String key) => (this[key] as num).toInt();
  int? intOrNull(String key) => (this[key] as num?)?.toInt();
  double dbl(String key) => (this[key] as num).toDouble();
  double? dblOrNull(String key) => (this[key] as num?)?.toDouble();
  bool boolean(String key) => this[key] as bool;
  bool? boolOrNull(String key) => this[key] as bool?;
  List<String> strings(String key) =>
      (this[key] as List<Object?>? ?? const []).cast<String>().toList();
  List<double> doubles(String key) => (this[key] as List<Object?>? ?? const [])
      .map((e) => (e! as num).toDouble())
      .toList();
  Map<String, Object?> obj(String key) => (this[key] as Map).cast<String, Object?>();
}
