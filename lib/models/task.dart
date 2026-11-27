/// A category of work the user tracks time against, e.g. "Research".
class Task {
  const Task({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    required this.createdAt,
    this.dailyGoalMinutes,
    this.archived = false,
  });

  final String id;
  final String name;

  /// ARGB colour, stored as an int so the model stays free of UI types.
  final int colorValue;

  /// Key into the icon catalogue in `ui/task_style.dart`.
  final String iconKey;

  /// Optional target per day. `null` means no goal.
  final int? dailyGoalMinutes;

  /// Archived tasks are hidden from the tracker but keep their history.
  final bool archived;

  final DateTime createdAt;

  Task copyWith({
    String? name,
    int? colorValue,
    String? iconKey,
    int? dailyGoalMinutes,
    bool clearGoal = false,
    bool? archived,
  }) {
    return Task(
      id: id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      dailyGoalMinutes:
          clearGoal ? null : dailyGoalMinutes ?? this.dailyGoalMinutes,
      archived: archived ?? this.archived,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': colorValue,
        'icon': iconKey,
        'dailyGoalMinutes': dailyGoalMinutes,
        'archived': archived,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        name: json['name'] as String,
        colorValue: json['color'] as int,
        iconKey: json['icon'] as String? ?? 'work',
        dailyGoalMinutes: json['dailyGoalMinutes'] as int?,
        archived: json['archived'] as bool? ?? false,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      );
}
