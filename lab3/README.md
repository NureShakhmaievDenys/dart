# Лабораторна робота 3 Асинхронний щоденник тренувань

Варіант №7. Застосунок розвиває об'єктно-орієнтовану модель щоденника
тренувань із ЛР №2, додаючи асинхронне сховище, Future, Stream та ізолят.

## Запуск

```console
dart pub get
dart format --set-exit-if-changed .
dart analyze
dart test
dart run
```

## Структура

- `lib/training_diary_async.dart` - модель `Training`, асинхронне сховище,
  Future-експерименти, потоки, ізолят і предметні події;
- `bin/lab3_training_diary.dart` - сценарій демонстрації всіх можливостей;
- `test/training_diary_async_test.dart` - вісім модульних тестів.

Логіка зберігається у `lib/`, а не у `bin/`, щоб її можна було тестувати та
повторно використовувати. Узагальнений `AsyncRepository<T extends Identifiable>`
не залежить від конкретного класу `Training`.

## Реалізовані вимоги

- асинхронні `save`, `load`, `delete` та `watchAll`;
- порівняння послідовного `await` і `Future.wait`;
- порівняння `Future.wait` і `.wait` з `ParallelWaitError`;
- демонстрація забутого `await` через `runZonedGuarded`;
- лінивий `async*`, single-subscription і broadcast-потоки;
- `StreamController`, явне скасування кожної `StreamSubscription`, події й
  конвеєр `where → map → take`;
- `Isolate.run` для підрахунку простих чисел і демонстрація ізоляції глобальних
  змінних;
- вісім тестів, зокрема помилка потоку й порядок подій.

## Залежності

`lints` у `dev_dependencies` підключає рекомендовані правила статичного
аналізу. Додатково ввімкнено `unawaited_futures` і `discarded_futures`, щоб
аналізатор виявляв пропущені `await`. `test` потрібен для модульних тестів.
Альтернативою була б ручна перевірка виводу програми, але вона не дає
відтворюваної перевірки поведінки Future і Stream.
