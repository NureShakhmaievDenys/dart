/// A value that can be stored and found by a repository.
abstract interface class Identifiable {
  /// Stable identifier of the value.
  String get id;
}

/// Intensity derived from a training heart rate.
enum WorkoutIntensity {
  low('низька', 0),
  moderate('помірна', 110),
  high('висока', 145),
  maximum('максимальна', 170);

  const WorkoutIntensity(this.label, this.minimumHeartRate);

  /// Human-readable Ukrainian label.
  final String label;

  /// Lower bound of the heart-rate interval.
  final int minimumHeartRate;

  /// Chooses intensity for [heartRate].
  static WorkoutIntensity fromHeartRate(int heartRate) {
    return switch (heartRate) {
      >= 170 => maximum,
      >= 145 => high,
      >= 110 => moderate,
      _ => low,
    };
  }
}

/// Base type for a category of training.
sealed class TrainingMode {
  const TrainingMode(this.label, this.caloriesPerMinute);

  /// Category title displayed in reports.
  final String label;

  /// Estimated calories spent in one minute.
  final double caloriesPerMinute;

  /// Estimates calories for a training of [durationMinutes].
  double estimateCalories(int durationMinutes) =>
      durationMinutes * caloriesPerMinute;

  /// Creates a mode from an activity name.
  factory TrainingMode.fromActivity(String activity) {
    final normalized = activity.toLowerCase();
    return switch (normalized) {
      'біг' => const RunningMode(),
      'плавання' => const SwimmingMode(),
      'велосипед' => const CyclingMode(),
      _ => const GeneralMode(),
    };
  }
}

/// Shared presentation behavior for separate branches of [TrainingMode].
mixin ModeLabel on TrainingMode {
  /// Label including the calorie coefficient.
  String get detailedLabel =>
      '$label (${caloriesPerMinute.toStringAsFixed(1)} ккал/хв)';
}

/// Running category.
final class RunningMode extends TrainingMode with ModeLabel {
  const RunningMode() : super('біг', 10.0);
}

/// Swimming category.
final class SwimmingMode extends TrainingMode with ModeLabel {
  const SwimmingMode() : super('плавання', 8.5);
}

/// Cycling category.
final class CyclingMode extends TrainingMode with ModeLabel {
  const CyclingMode() : super('велосипед', 7.5);
}

/// Category for yoga, strength training and walking.
final class GeneralMode extends TrainingMode {
  const GeneralMode() : super('загальне', 5.0);
}

/// Immutable training entity. The primary constructor creates all final fields.
final class Training(
  @override final String id, {
  required final DateTime date,
  required final String activity,
  required final int durationMinutes,
  required final double distanceKilometers,
  required final int heartRate,
  required final String wellbeing,
  required final TrainingMode mode,
}) implements Identifiable {
  static final Map<String, Training> _cache = <String, Training>{};

  /// Parses a semicolon-separated training line.
  factory Training.fromCsv(String line) {
    final fields = line.split(';');
    if (fields.length != 6) {
      throw FormatException('Очікується 6 полів, отримано ${fields.length}.');
    }

    final date = DateTime.tryParse(fields[0]);
    final duration = int.tryParse(fields[2]);
    final distance = double.tryParse(fields[3]);
    final heartRate = int.tryParse(fields[4]);
    if (date == null || date.toIso8601String().substring(0, 10) != fields[0]) {
      throw FormatException('Некоректна дата: ${fields[0]}.');
    }
    if (duration == null || distance == null || heartRate == null) {
      throw const FormatException('Некоректне числове поле.');
    }

    final activity = fields[1].trim();
    final wellbeing = fields[5].trim();
    final training = Training(
      '${fields[0]}-$activity',
      date: date,
      activity: activity,
      durationMinutes: duration,
      distanceKilometers: distance,
      heartRate: heartRate,
      wellbeing: wellbeing,
      mode: TrainingMode.fromActivity(activity),
    );
    final violations = training.validationErrors;
    if (violations.isNotEmpty) {
      throw FormatException(violations.join(', '));
    }
    return training;
  }

  /// Returns a cached instance with [id], or creates and caches a new one.
  factory Training.cached({
    required String id,
    required DateTime date,
    required String activity,
    required int durationMinutes,
    required double distanceKilometers,
    required int heartRate,
    required String wellbeing,
    required TrainingMode mode,
  }) {
    return _cache.putIfAbsent(
      id,
      () => Training(
        id,
        date: date,
        activity: activity,
        durationMinutes: durationMinutes,
        distanceKilometers: distanceKilometers,
        heartRate: heartRate,
        wellbeing: wellbeing,
        mode: mode,
      ),
    );
  }

  /// Intensity calculated from [heartRate].
  WorkoutIntensity get intensity => WorkoutIntensity.fromHeartRate(heartRate);

  /// Errors that violate the domain constraints.
  List<String> get validationErrors {
    final errors = <String>[];
    if (date.year < 2020 || date.year > 2030) {
      errors.add('рік має бути в межах 2020-2030');
    }
    if (activity.isEmpty) errors.add('вид активності не може бути порожнім');
    if (durationMinutes <= 0 || durationMinutes > 600) {
      errors.add('тривалість має бути в межах 1-600 хвилин');
    }
    if (distanceKilometers < 0 || distanceKilometers > 300) {
      errors.add('дистанція має бути в межах 0-300 км');
    }
    if (heartRate < 40 || heartRate > 230) {
      errors.add('пульс має бути в межах 40-230');
    }
    if (wellbeing.isEmpty) errors.add('самопочуття не може бути порожнім');
    return errors;
  }

  /// Estimated calories delegated to the polymorphic [TrainingMode].
  double get estimatedCalories => mode.estimateCalories(durationMinutes);

  @override
  String toString() =>
      '$activity: $durationMinutes хв, ${distanceKilometers.toStringAsFixed(1)} км';

  @override
  bool operator ==(Object other) {
    return other is Training &&
        other.id == id &&
        other.date == date &&
        other.activity == activity &&
        other.durationMinutes == durationMinutes &&
        other.distanceKilometers == distanceKilometers &&
        other.heartRate == heartRate &&
        other.wellbeing == wellbeing;
  }

  @override
  int get hashCode => Object.hash(
    id,
    date,
    activity,
    durationMinutes,
    distanceKilometers,
    heartRate,
    wellbeing,
  );
}

/// Generic in-memory storage for identifiable domain objects.
final class Repository<T extends Identifiable> {
  final Map<String, T> _items = <String, T>{};

  /// All stored values.
  Iterable<T> get all => _items.values;

  /// Adds or replaces a value with the same identifier.
  void add(T item) => _items[item.id] = item;

  /// Finds a value by [id].
  T? findById(String id) => _items[id];

  /// Selects stored values matching [test].
  Iterable<T> where(bool Function(T item) test) => _items.values.where(test);
}

/// Convenience operations for report dates.
extension TrainingDateExtension on DateTime {
  /// ISO date without a time component.
  String get isoDate => toIso8601String().substring(0, 10);

  /// Whole number of days from this date to [reference].
  int daysUntil(DateTime reference) => reference.difference(this).inDays;
}

/// Result of parsing all source lines.
typedef ParseBatch = ({List<Training> items, List<String> errors});

/// Parses [lines] while retaining descriptions of incorrect rows.
ParseBatch parseTrainingLines(Iterable<String> lines) {
  final items = <Training>[];
  final errors = <String>[];
  for (final line in lines) {
    try {
      items.add(Training.fromCsv(line));
    } on FormatException catch (error) {
      errors.add('$line -> ${error.message}');
    }
  }
  return (items: items, errors: errors);
}

/// Returns count, total duration, total distance and average heart rate.
({int count, int totalMinutes, double totalDistance, double averageHeartRate})
calculateStatistics(Iterable<Training> items) {
  final list = items.toList();
  final totalMinutes = list
      .map((item) => item.durationMinutes)
      .fold(0, (sum, value) => sum + value);
  final totalDistance = list
      .map((item) => item.distanceKilometers)
      .fold(0.0, (sum, value) => sum + value);
  final averageHeartRate = list.isEmpty
      ? 0.0
      : list
                .map((item) => item.heartRate)
                .fold(0, (sum, value) => sum + value) /
            list.length;
  return (
    count: list.length,
    totalMinutes: totalMinutes,
    totalDistance: totalDistance,
    averageHeartRate: averageHeartRate,
  );
}

/// Describes [mode] with an exhaustive switch expression and a guard.
String describeMode(TrainingMode mode, Training training) {
  return switch (mode) {
    RunningMode() when training.heartRate >= 150 => 'інтенсивний біг',
    RunningMode() => 'легкий біг',
    SwimmingMode() => 'плавання',
    CyclingMode() => 'велосипед',
    GeneralMode() => 'загальне тренування',
    ModeLabel() => 'тренування',
  };
}

/// Builds a report from training entities.
String buildReport({
  required List<Training> items,
  required List<String> errors,
  required ({
    int count,
    int totalMinutes,
    double totalDistance,
    double averageHeartRate,
  })
  statistics,
  required int uniqueCount,
  required bool cacheReuseConfirmed,
}) {
  final referenceDate = DateTime(2026, 11, 1);
  final buffer = StringBuffer()
    ..writeln('ЩОДЕННИК ТРЕНУВАНЬ - ЛР 2')
    ..writeln('Коректних: ${statistics.count}; відхилених: ${errors.length}')
    ..writeln('Тривалість: ${statistics.totalMinutes} хв')
    ..writeln('Дистанція: ${statistics.totalDistance.toStringAsFixed(1)} км')
    ..writeln(
      'Середній пульс: ${statistics.averageHeartRate.toStringAsFixed(1)}',
    )
    ..writeln('Унікальних у Set: $uniqueCount')
    ..writeln('Кешування підтверджено: ${cacheReuseConfirmed ? 'так' : 'ні'}')
    ..writeln('\nТренування:');

  for (final item
      in items..sort(
        (left, right) => right.durationMinutes.compareTo(left.durationMinutes),
      )) {
    final label = switch (item.mode) {
      RunningMode mode => mode.detailedLabel,
      SwimmingMode mode => mode.detailedLabel,
      CyclingMode mode => mode.detailedLabel,
      GeneralMode() => item.mode.label,
      ModeLabel mode => mode.detailedLabel,
    };
    buffer.writeln(
      '${item.date.isoDate} | ${describeMode(item.mode, item)} | '
      '${item.intensity.label} | $label | ${item.estimatedCalories.toStringAsFixed(0)} ккал | '
      '${item.date.daysUntil(referenceDate)} дн.',
    );
  }

  buffer.writeln('\nПомилки:');
  errors.forEach(buffer.writeln);
  return buffer.toString();
}

/// Source records inherited from laboratory work 1.
const sourceLines = <String>[
  '2026-10-02;біг;42;7.2;148;добре',
  '2026-10-03;йога;50;0;92;відмінно',
  '2026-10-05;плавання;35;1.1;132;добре',
  '2026-10-06;велосипед;65;18.4;142;добре',
  '2026-10-08;біг;38;6.0;164;втома',
  '2026-10-10;силове;55;0;126;добре',
  '2026-10-12;ходьба;75;5.8;105;добре',
  '2026-10-14;біг;31;5.0;151;нормально',
  '2026-10-16;плавання;40;1.3;136;добре',
  '2026-10-18;велосипед;90;27.5;145;відмінно',
  '2026-10-20;йога;45;0;88;добре',
  '2026-10-22;біг;47;8.1;158;втома',
  '2026-10-24;ходьба;60;4.7;101;добре',
  '2026-10-26;силове;58;0;130;нормально',
  '2026-10-28;біг;36;5.5;144;добре',
  '2026-10-29;плавання;не число;1.0;128;добре',
  '2026-10-30;велосипед;50;12.0;140',
  '2026-13-01;йога;40;0;90;добре',
];
