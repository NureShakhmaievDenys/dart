import 'package:lab2_training_diary/training_diary.dart';

void main() {
  final result = parseTrainingLines(sourceLines);
  final repository = Repository<Training>();
  for (final training in result.items) {
    repository.add(training);
  }

  final (:count, :totalMinutes, :totalDistance, :averageHeartRate) =
      calculateStatistics(repository.all);
  final first = result.items.first;
  final duplicate = Training(
    first.id,
    date: first.date,
    activity: first.activity,
    durationMinutes: first.durationMinutes,
    distanceKilometers: first.distanceKilometers,
    heartRate: first.heartRate,
    wellbeing: first.wellbeing,
    mode: first.mode,
  );
  final cachedFirst = Training.cached(
    id: first.id,
    date: first.date,
    activity: first.activity,
    durationMinutes: first.durationMinutes,
    distanceKilometers: first.distanceKilometers,
    heartRate: first.heartRate,
    wellbeing: first.wellbeing,
    mode: first.mode,
  );
  final reusedCachedFirst = Training.cached(
    id: first.id,
    date: first.date,
    activity: first.activity,
    durationMinutes: first.durationMinutes,
    distanceKilometers: first.distanceKilometers,
    heartRate: first.heartRate,
    wellbeing: first.wellbeing,
    mode: first.mode,
  );
  final uniqueCount = <Training>{first, duplicate}.length;

  print(
    buildReport(
      items: repository.all.toList(),
      errors: result.errors,
      statistics: (
        count: count,
        totalMinutes: totalMinutes,
        totalDistance: totalDistance,
        averageHeartRate: averageHeartRate,
      ),
      uniqueCount: uniqueCount,
      cacheReuseConfirmed: identical(cachedFirst, reusedCachedFirst),
    ),
  );
}
