# Лабораторна робота 4 Щоденник тренувань

Варіант №7. Пакет містить консольний застосунок для JSON-даних і HTTP-сервіс на shelf.

## Запуск

```console
dart pub get
dart run bin/training_cli.dart list
dart run bin/training_cli.dart add --activity біг --duration 40 --distance 6.2 --heart-rate 145
dart run bin/training_server.dart
dart analyze
dart test
```

Маршрути сервера: `GET /items`, `GET /items?activity=біг`, `GET /items/<id>`, `POST /items`.

## Структура

`bin/` містить тільки запуск CLI і сервера. Публічний фасад `lib/lab4_training_diary.dart` експортує API, а реалізація прихована в `lib/src/training_diary.dart`. Це дає змогу тестувати логіку без запуску процесів.

## Залежності

- `args` - команди й опції CLI;
- `path` - переносне створення шляхів через `p.join`;
- `http` - зовнішній REST API через замінний `http.Client`;
- `shelf`, `shelf_router` - HTTP-сервер і маршрути;
- `test` у `dev_dependencies`, бо потрібен лише під час розробки й перевірки;
- `lints` у `dev_dependencies` - рекомендовані правила аналізатора.

Альтернатива ручному розбору аргументів - `args`; для сервера альтернативою був би власний `HttpServer`, але shelf дає middleware і маршрутизацію.
