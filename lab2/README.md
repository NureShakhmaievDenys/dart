# Лабораторна робота 2 Щоденник тренувань

Варіант №7. Лабораторна робота переробляє щоденник тренувань з ЛР №1 на
об'єктно-орієнтовану модель.

## Запуск і перевірка

```console
dart pub get
dart format --set-exit-if-changed .
dart analyze
dart fix --dry-run
dart run
```

## Структура

- `bin/` містить тільки точку входу та складання сценарію запуску.
- `lib/training_diary.dart` містить бібліотеку моделі: сутність `Training`,
  sealed-ієрархію категорій, enum, mixin, extension, generic-репозиторій,
  розбір CSV і звіт.
- `docs/switch_experiment.md` документує експеримент із вичерпністю
  `switch` для sealed-класу.

Це відокремлює консольний інтерфейс від повторно використовуваної предметної
логіки. `Training` має тільки `final` поля, тому після створення об'єкт не
може опинитися в частково зміненому стані. Первинний конструктор стисло
оголошує поля й замінює явний генеративний конструктор без зміни поведінки.

## Реалізовані вимоги

- `Training.fromCsv` замінює розбір із ЛР №1, а `Training.cached` показує
  фабричний конструктор і кешування;
- `==` і `hashCode` забезпечують порівняння значень у `Set`;
- `TrainingMode` є sealed-ієрархією з чотирма підтипами та поліморфним
  методом `estimateCalories`;
- `ModeLabel on TrainingMode` підмішується до двох незалежних підтипів;
- `Repository<T extends Identifiable>` показує обмежені generics;
- `WorkoutIntensity` - enum з полями, конструктором і методом;
- record повертається з `calculateStatistics` та деструктурується в `main`;
- `describeMode` використовує pattern matching із guard `when`;
- `TrainingDateExtension` доповнює `DateTime` предметно корисними методами.

## Залежності

Єдина залежність із pub.dev - `lints` у `dev_dependencies`. Вона підключає
рекомендовані правила статичного аналізу Dart. Альтернатива - не підключати
пакет і тримати власний набір правил, але для навчального проєкту
`package:lints/recommended.yaml` є простішим і стандартизованим рішенням.
Робоча логіка не потребує сторонніх пакетів: колекції, `DateTime`, records,
patterns і `StringBuffer` надає стандартна бібліотека Dart.

Результати `dart analyze` і `dart fix --dry-run` збережено у файлах
`dart_analyze_output.txt` і `dart_fix_dry_run_output.txt`. Окремо в
`docs/set_experiment.md` наведено експеримент із `Set`.
