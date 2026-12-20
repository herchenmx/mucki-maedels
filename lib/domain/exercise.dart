import 'equipment.dart';
import 'muscle_group.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.equipment,
    required this.muscle,
    this.family,
    this.baseKg,
    this.baseOptions,
    this.isCustom = false,
  });

  final String id;

  /// Full display name, e.g. "Squat (Smith machine)".
  final String name;

  /// Groups variants in the list ("Squat"). Null for custom exercises.
  final String? family;
  final Equipment equipment;
  final MuscleGroup muscle;

  /// Overrides the equipment's default base (e.g. a trap bar).
  final double? baseKg;
  final List<double>? baseOptions;
  final bool isCustom;

  double get defaultBaseKg => equipment.hasBase ? (baseKg ?? equipment.defaultBaseKg) : 0;

  List<double> get quickBaseOptions => equipment.hasBase ? (baseOptions ?? equipment.baseOptions) : const [];

  /// Short part shown under a family heading: "Smith machine".
  String get variantLabel {
    final f = family;
    if (f != null && name.startsWith('$f (') && name.endsWith(')')) {
      return name.substring(f.length + 2, name.length - 1);
    }
    return name;
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'equipment': equipment.name,
        'muscle': muscle.name,
        'baseKg': baseKg,
      };

  /// Null when the stored entry is unreadable.
  static Exercise? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final equipment = Equipment.byName(json['equipment'] as String?);
    final muscle = MuscleGroup.byName(json['muscle'] as String?);
    final base = json['baseKg'];
    if (id is! String || name is! String || equipment == null || muscle == null) return null;
    return Exercise(
      id: id,
      name: name,
      equipment: equipment,
      muscle: muscle,
      baseKg: base is num ? base.toDouble() : null,
      isCustom: true,
    );
  }

  Exercise copyWith({String? name, Equipment? equipment, MuscleGroup? muscle, double? baseKg}) => Exercise(
        id: id,
        name: name ?? this.name,
        equipment: equipment ?? this.equipment,
        muscle: muscle ?? this.muscle,
        baseKg: baseKg ?? this.baseKg,
        isCustom: isCustom,
      );
}
