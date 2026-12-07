import 'dart:async';

import 'package:lab3_training_diary/training_diary_async.dart';
import 'package:test/test.dart';

void main() {
  late AsyncRepository<Training> repository;
  late Training running;
  late Training swimming;

  setUp(() {
    repository = AsyncRepository<Training>(latency: Duration.zero);
    running = Training.fromCsv('2026-10-02;біг;42;7.2;148');
    swimming = Training.fromCsv('2026-10-05;плавання;35;1.1;132');
  });

  group('AsyncRepository', () {
    test('saves and loads an item', () async {
      await repository.save(running);

      expect(await repository.load(running.id), same(running));
    });

    test('returns null for an unknown identifier', () async {
      expect(await repository.load('missing'), isNull);
    });

    test('deletes an existing item', () async {
      await repository.save(running);

      expect(await repository.delete(running.id), isTrue);
      expect(await repository.load(running.id), isNull);
    });

    test('async generator emits stored items in insertion order', () async {
      await repository.save(running);
      await repository.save(swimming);

      await expectLater(
        repository.watchAll(interval: Duration.zero).map((item) => item.id),
        emitsInOrder(<Object>[running.id, swimming.id, emitsDone]),
      );
    });
  });

  group('Streams and futures', () {
    test(
      'single-subscription controller preserves events added before listening',
      () async {
        final result = await collectWithListen(
          preloadedEventStream(const <TrainingEvent>[
            TrainingEvent(TrainingEventType.saved, 'a', 'one'),
            TrainingEvent(TrainingEventType.deleted, 'a', 'two'),
            TrainingEvent(TrainingEventType.warning, 'a', 'three'),
          ]),
        );

        expect(result.errors, isEmpty);
        expect(result.events.map((event) => event.message), <String>[
          'one',
          'two',
          'three',
        ]);
      },
    );

    test('event stream reports an error without cancelling listen', () async {
      final comparison = await compareStreamErrorHandling();

      expect(comparison.awaitForEvents, 1);
      expect(comparison.listenEvents, 1);
      expect(comparison.listenErrors, 1);
    });

    test(
      'important-event pipeline filters warning and preserves order',
      () async {
        final output = await importantEventMessages(
          Stream<TrainingEvent>.fromIterable(const <TrainingEvent>[
            TrainingEvent(TrainingEventType.warning, 'a', 'skip'),
            TrainingEvent(TrainingEventType.saved, 'a', 'first'),
            TrainingEvent(TrainingEventType.deleted, 'a', 'second'),
          ]),
        ).toList();

        expect(output, <String>['saved: first', 'deleted: second']);
      },
    );

    test('forgotten await reaches the zone instead of local catch', () async {
      final result = await demonstrateForgottenAwait();

      expect(result, (caughtLocally: false, reachedZone: true));
    });
  });
}
