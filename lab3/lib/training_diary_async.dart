import 'dart:async';
import 'dart:isolate';

/// An object that has a stable identifier.
abstract interface class Identifiable {
  /// Stable identifier used by repositories.
  String get id;
}

/// Immutable training entry used by the asynchronous laboratory work.
final class Training(
  @override final String id, {
  required final DateTime date,
  required final String activity,
  required final int durationMinutes,
  required final double distanceKilometers,
  required final int heartRate,
}) implements Identifiable {
  /// Parses one semicolon-separated training record.
  factory Training.fromCsv(String line) {
    final fields = line.split(';');
    if (fields.length != 5) {
      throw FormatException('Очікується 5 полів, отримано ${fields.length}.');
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
    if (duration <= 0 || distance < 0 || heartRate < 40 || heartRate > 230) {
      throw const FormatException('Значення поза допустимим діапазоном.');
    }
    final activity = fields[1].trim();
    if (activity.isEmpty) {
      throw const FormatException('Вид активності не може бути порожнім.');
    }
    return Training(
      '${fields[0]}-$activity',
      date: date,
      activity: activity,
      durationMinutes: duration,
      distanceKilometers: distance,
      heartRate: heartRate,
    );
  }

  @override
  String toString() => '$activity ($durationMinutes хв)';
}

/// Asynchronous in-memory repository with simulated I/O latency.
final class AsyncRepository<T extends Identifiable> {
  /// Creates a repository with simulated operation [latency].
  AsyncRepository({this.latency = const Duration(milliseconds: 80)});

  final Duration latency;
  final Map<String, T> _items = <String, T>{};

  /// Saves [item] after simulated I/O.
  Future<void> save(T item) async {
    await Future<void>.delayed(latency);
    _items[item.id] = item;
  }

  /// Loads an item by [id], returning `null` when absent.
  Future<T?> load(String id) async {
    await Future<void>.delayed(latency);
    return _items[id];
  }

  /// Deletes an item by [id] and reports whether it existed.
  Future<bool> delete(String id) async {
    await Future<void>.delayed(latency);
    return _items.remove(id) != null;
  }

  /// Emits stored values one by one only after a subscription is made.
  Stream<T> watchAll({
    Duration interval = const Duration(milliseconds: 35),
  }) async* {
    print('async* generator started');
    for (final item in _items.values) {
      await Future<void>.delayed(interval);
      yield item;
    }
  }
}

/// Type of a domain event sent through a stream.
enum TrainingEventType { saved, deleted, warning }

/// An event produced by a change in the training diary.
final class TrainingEvent {
  /// Creates an event with its [type], [trainingId] and message.
  const TrainingEvent(this.type, this.trainingId, this.message);

  final TrainingEventType type;
  final String trainingId;
  final String message;

  @override
  String toString() => '${type.name}: $trainingId - $message';
}

/// Produces a single-subscription stream with events buffered before listening.
Stream<TrainingEvent> preloadedEventStream(Iterable<TrainingEvent> events) {
  final controller = StreamController<TrainingEvent>();
  for (final event in events) {
    controller.add(event);
  }
  unawaited(controller.close());
  return controller.stream;
}

/// Collects a stream through [Stream.listen] and always cancels the subscription.
Future<({List<TrainingEvent> events, List<Object> errors})> collectWithListen(
  Stream<TrainingEvent> stream,
) async {
  final events = <TrainingEvent>[];
  final errors = <Object>[];
  final completed = Completer<void>();
  late StreamSubscription<TrainingEvent> subscription;
  subscription = stream.listen(
    events.add,
    onError: errors.add,
    onDone: completed.complete,
    cancelOnError: false,
  );
  await completed.future;
  await subscription.cancel();
  return (events: events, errors: errors);
}

/// Creates a stream with an error between two domain events.
Stream<TrainingEvent> eventStreamWithError() async* {
  yield const TrainingEvent(TrainingEventType.saved, 't-1', 'Збережено');
  throw StateError('Помилка потоку');
  // ignore: dead_code
  yield const TrainingEvent(TrainingEventType.deleted, 't-1', 'Видалено');
}

/// Compares `await for` and `listen(cancelOnError: false)` on separate streams.
Future<({int awaitForEvents, int listenEvents, int listenErrors})>
compareStreamErrorHandling() async {
  var awaitForEvents = 0;
  try {
    await for (final _ in eventStreamWithError()) {
      awaitForEvents++;
    }
  } on StateError {
    // The error stops await for and reaches this handler.
  }

  final listened = await collectWithListen(eventStreamWithError());
  return (
    awaitForEvents: awaitForEvents,
    listenEvents: listened.events.length,
    listenErrors: listened.errors.length,
  );
}

/// Shows that a single-subscription stream rejects a second listener, unlike broadcast.
Future<
  ({String singleSubscriptionResult, int broadcastFirst, int broadcastSecond})
>
compareStreamKinds() async {
  final singleController = StreamController<int>();
  singleController
    ..add(1)
    ..add(2);
  unawaited(singleController.close());
  final single = singleController.stream;
  await single.toList();
  String singleResult;
  try {
    await single.toList();
    singleResult = 'друга підписка дозволена';
  } on StateError catch (error) {
    singleResult = error.message.toString();
  }

  final controller = StreamController<int>.broadcast();
  final first = <int>[];
  final second = <int>[];
  final firstSubscription = controller.stream.listen(first.add);
  final secondSubscription = controller.stream.listen(second.add);
  controller
    ..add(1)
    ..add(2);
  await controller.close();
  await firstSubscription.cancel();
  await secondSubscription.cancel();
  return (
    singleSubscriptionResult: singleResult,
    broadcastFirst: first.length,
    broadcastSecond: second.length,
  );
}

/// Returns a transformed event stream using where, map and take.
Stream<String> importantEventMessages(Stream<TrainingEvent> events) {
  return events
      .where((event) => event.type != TrainingEventType.warning)
      .map((event) => '${event.type.name}: ${event.message}')
      .take(2);
}

/// Measures sequential and concurrent waiting for three delayed operations.
Future<({Duration sequential, Duration concurrent})>
compareFutureTiming() async {
  Future<String> operation(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return name;
  }

  final sequentialWatch = Stopwatch()..start();
  await operation('A');
  await operation('B');
  await operation('C');
  sequentialWatch.stop();

  final concurrentWatch = Stopwatch()..start();
  await Future.wait(<Future<String>>[
    operation('A'),
    operation('B'),
    operation('C'),
  ]);
  concurrentWatch.stop();
  return (
    sequential: sequentialWatch.elapsed,
    concurrent: concurrentWatch.elapsed,
  );
}

/// Compares error information from Future.wait and the List.wait extension.
Future<({String futureWait, String listWait})> compareFutureErrors() async {
  Future<String> operation(String name, {bool fails = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    if (fails) throw StateError('Помилка операції $name');
    return name;
  }

  String futureWait;
  try {
    await Future.wait(<Future<String>>[
      operation('A'),
      operation('B', fails: true),
      operation('C'),
    ]);
    futureWait = 'помилки немає';
  } on StateError catch (error) {
    futureWait = error.message.toString();
  }

  String listWait;
  try {
    await <Future<String>>[
      operation('A'),
      operation('B', fails: true),
      operation('C'),
    ].wait;
    listWait = 'помилки немає';
  } on ParallelWaitError catch (error) {
    listWait = 'ParallelWaitError: ${error.errors.length} результатів';
  }
  return (futureWait: futureWait, listWait: listWait);
}

/// Demonstrates that try/catch around an un-awaited call cannot catch its error.
Future<({bool caughtLocally, bool reachedZone})>
demonstrateForgottenAwait() async {
  var caughtLocally = false;
  var reachedZone = false;
  final errorDelivered = Completer<void>();

  runZonedGuarded<void>(
    () {
      Future<void> failsLater() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        throw StateError('Асинхронна помилка');
      }

      try {
        unawaited(failsLater());
      } on StateError {
        caughtLocally = true;
      }
    },
    (Object _, StackTrace _) {
      reachedZone = true;
      errorDelivered.complete();
    },
  );

  await errorDelivered.future.timeout(const Duration(seconds: 1));

  return (caughtLocally: caughtLocally, reachedZone: reachedZone);
}

int _globalCounter = 0;

/// Counts prime numbers up to [limit] to simulate a CPU-heavy operation.
int countPrimes(int limit) {
  var count = 0;
  for (var value = 2; value <= limit; value++) {
    var prime = true;
    for (var divisor = 2; divisor * divisor <= value; divisor++) {
      if (value % divisor == 0) {
        prime = false;
        break;
      }
    }
    if (prime) count++;
  }
  return count;
}

/// Measures direct computation and the same computation in a separate isolate.
Future<({Duration direct, Duration isolate, int primes, int globalAfter})>
measureIsolateWork({int limit = 35000}) async {
  _globalCounter = 0;
  final directWatch = Stopwatch()..start();
  final primes = countPrimes(limit);
  directWatch.stop();

  final isolateWatch = Stopwatch()..start();
  final isolatePrimes = await Isolate.run(() {
    _globalCounter = 99;
    return countPrimes(limit);
  });
  isolateWatch.stop();
  if (primes != isolatePrimes) {
    throw StateError('Результати обчислень відрізняються.');
  }
  return (
    direct: directWatch.elapsed,
    isolate: isolateWatch.elapsed,
    primes: primes,
    globalAfter: _globalCounter,
  );
}

/// Input records for the training diary.
const sourceLines = <String>[
  '2026-10-02;біг;42;7.2;148',
  '2026-10-03;йога;50;0;92',
  '2026-10-05;плавання;35;1.1;132',
  '2026-10-06;велосипед;65;18.4;142',
  '2026-10-08;біг;38;6.0;164',
];
