import 'package:lab3_training_diary/training_diary_async.dart';

Future<void> main() async {
  final repository = AsyncRepository<Training>();
  final trainings = sourceLines.map(Training.fromCsv).toList();
  for (final training in trainings) {
    await repository.save(training);
  }

  // The generator body has not executed before this subscription.
  final generated = <Training>[];
  await for (final training in repository.watchAll()) {
    generated.add(training);
  }

  final bufferedEvents = await collectWithListen(
    preloadedEventStream(<TrainingEvent>[
      TrainingEvent(TrainingEventType.saved, trainings[0].id, 'Додано біг'),
      TrainingEvent(TrainingEventType.saved, trainings[1].id, 'Додано йогу'),
      const TrainingEvent(
        TrainingEventType.warning,
        'system',
        'Перевірити пульс',
      ),
    ]),
  );
  final transformed = await importantEventMessages(
    Stream<TrainingEvent>.fromIterable(bufferedEvents.events),
  ).toList();
  final timing = await compareFutureTiming();
  final futureErrors = await compareFutureErrors();
  final forgottenAwait = await demonstrateForgottenAwait();
  final streamErrors = await compareStreamErrorHandling();
  final streamKinds = await compareStreamKinds();
  final isolate = await measureIsolateWork();

  print('ЛР 3 - асинхронний щоденник тренувань');
  print('async* передав ${generated.length} тренувань.');
  print('Буферизованих подій: ${bufferedEvents.events.length}.');
  print('Конвеєр подій: $transformed');
  print(
    'Послідовно: ${timing.sequential.inMilliseconds} мс; '
    'одночасно: ${timing.concurrent.inMilliseconds} мс.',
  );
  print('Future.wait: ${futureErrors.futureWait}.');
  print('.wait: ${futureErrors.listWait}.');
  print(
    'Забутий await: локально=${forgottenAwait.caughtLocally}, '
    'зона=${forgottenAwait.reachedZone}.',
  );
  print(
    'Потік з помилкою: await for=${streamErrors.awaitForEvents}, '
    'listen=${streamErrors.listenEvents}, помилок=${streamErrors.listenErrors}.',
  );
  print('Single subscription: ${streamKinds.singleSubscriptionResult}.');
  print(
    'Broadcast: ${streamKinds.broadcastFirst} і ${streamKinds.broadcastSecond} подій.',
  );
  print(
    'Прості числа: ${isolate.primes}; напряму=${isolate.direct.inMilliseconds} мс; '
    'ізолят=${isolate.isolate.inMilliseconds} мс; глобальна=${isolate.globalAfter}.',
  );
}
