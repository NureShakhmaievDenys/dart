# Лабораторна робота 4 Щоденник тренувань

Варіант №7. Пакет містить консольний застосунок для JSON-даних і HTTP-сервіс на shelf.

## Запуск

```console
dart pub get
dart run bin/training_cli.dart list
dart run bin/training_cli.dart add --activity біг --duration 40 --distance 6.2 --heart-rate 145
dart run bin/training_cli.dart tip
dart run bin/training_server.dart
dart analyze
dart test
```

Маршрути сервера: `GET /items`, `GET /items?activity=біг`, `GET /items/<id>`, `POST /items`.

Команда `tip` виконує `GET` до адреси `https://dummyjson.com/quotes/random`, яка задана у константі `defaultTipUrl`. Вона виводить пораду в stdout. `SocketException`, `ClientException`, помилка HTTP-статусу й некоректний JSON мають окремі повідомлення у stderr; HTTP-клієнт закривається у `finally`.

## Структура

`bin/` містить тільки запуск CLI і сервера. Публічний фасад `lib/lab4_training_diary.dart` експортує API, а реалізація прихована в `lib/src/training_diary.dart`. Це дає змогу тестувати логіку без запуску процесів.

Дані зберігаються у `data/trainings.json`: JSON є простим, текстовим і придатним для перенесення між CLI та shelf-сервером. На старті `training_server.dart` завантажує цей файл у репозиторій пам'яті. Альтернативами були SQLite та спільне сховище в пам'яті; вони не потрібні для невеликого автономного навчального застосунку, а сховище лише в пам'яті втрачало б дані після перезапуску.

## Типобезпека: `!`, `late`, `dynamic`

У робочому коді не використано оператор `!`, щоб не перетворювати можливу відсутність значення на помилку виконання. `late ArgResults args` застосовано лише тому, що значення гарантовано присвоюється після успішного розбору аргументів і до першого читання. Тип `dynamic` не застосовується: JSON перевіряється через `Object?`, `is` та явні перетворення, тому помилки структури відповіді або файлу обробляються контрольовано.

## Залежності

- `args` - команди й опції CLI;
- `path` - переносне створення шляхів через `p.join`;
- `http` - зовнішній REST API через замінний `http.Client`;
- `shelf`, `shelf_router` - HTTP-сервер і маршрути;
- `test` у `dev_dependencies`, бо потрібен лише під час розробки й перевірки;
- `lints` у `dev_dependencies` - рекомендовані правила аналізатора.

Альтернатива ручному розбору аргументів - `args`; для сервера альтернативою був би власний `HttpServer`, але shelf дає middleware і маршрутизацію.

