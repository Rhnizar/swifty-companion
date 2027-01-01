/// The part of a level after the decimal point, as a percentage:
/// level 7.42 is 42% of the way to level 8.
int levelPercent(double level) =>
    ((level - level.floorToDouble()) * 100 + 1e-6).floor();

class Skill {
  const Skill(this.name, this.level);

  final String name;
  final double level;

  int get percent => levelPercent(level);
}

class Project {
  const Project(this.name, {required this.mark, required this.passed});

  final String name;

  /// Null when 42 gives no mark.
  final int? mark;
  final bool passed;
}

class Student {
  const Student({
    required this.login,
    required this.displayName,
    required this.level,
    required this.wallet,
    required this.evaluationPoints,
    this.email,
    this.phone,
    this.location,
    this.imageUrl,
    this.skills = const [],
    this.projects = const [],
  });

  /// Reads the answer of `/v2/users/:login`.
  factory Student.fromJson(Map<String, dynamic> json) {
    final cursus = _mainCursus(_maps(json['cursus_users']));
    final image = json['image'];
    final versions = image is Map ? image['versions'] : null;
    final login = json['login'] as String;
    return Student(
      login: login,
      displayName:
          _text(json['usual_full_name']) ?? _text(json['displayname']) ?? login,
      email: _text(json['email']),
      phone: _text(json['phone']),
      location: _text(json['location']),
      imageUrl:
          (versions is Map ? _text(versions['medium']) : null) ??
          (image is Map ? _text(image['link']) : null),
      wallet: (json['wallet'] as num?)?.toInt() ?? 0,
      evaluationPoints: (json['correction_point'] as num?)?.toInt() ?? 0,
      level: (cursus?['level'] as num?)?.toDouble() ?? 0,
      skills: [
        for (final skill in _maps(cursus?['skills']))
          Skill(
            _text(skill['name']) ?? 'Unnamed skill',
            (skill['level'] as num?)?.toDouble() ?? 0,
          ),
      ]..sort((a, b) => b.level.compareTo(a.level)),
      projects: _finishedProjects(_maps(json['projects_users'])),
    );
  }

  final String login;
  final String displayName;
  final double level;
  final int wallet;
  final int evaluationPoints;

  /// These can be missing in the 42 API.
  final String? email;

  /// 42 sends the word `hidden` instead of a number it keeps private.
  final String? phone;
  final String? location;
  final String? imageUrl;

  final List<Skill> skills;

  /// Finished projects only, passed and failed.
  final List<Project> projects;
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

List<Map<String, dynamic>> _maps(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : [];

/// A student can have several cursus, such as the Piscine and 42cursus. Takes
/// the main one, or the most recent when there is no main one.
Map<String, dynamic>? _mainCursus(List<Map<String, dynamic>> all) {
  bool isMain(Map<String, dynamic> entry) {
    final cursus = entry['cursus'];
    return cursus is Map && cursus['kind'] == 'main';
  }

  final main = all.where(isMain).toList();
  final candidates = main.isEmpty ? [...all] : main;
  if (candidates.isEmpty) return null;
  // ISO dates sort correctly as text.
  candidates.sort(
    (a, b) =>
        (_text(b['begin_at']) ?? '').compareTo(_text(a['begin_at']) ?? ''),
  );
  return candidates.first;
}

/// Finished projects, passed or failed, most recent first.
List<Project> _finishedProjects(List<Map<String, dynamic>> all) {
  final finished = all.where((p) => p['status'] == 'finished').toList()
    ..sort(
      (a, b) =>
          (_text(b['marked_at']) ?? '').compareTo(_text(a['marked_at']) ?? ''),
    );
  return [
    for (final entry in finished)
      Project(
        _projectName(entry['project']),
        mark: (entry['final_mark'] as num?)?.toInt(),
        passed: entry['validated?'] == true,
      ),
  ];
}

String _projectName(Object? project) =>
    (project is Map ? _text(project['name']) : null) ?? 'Unnamed project';
