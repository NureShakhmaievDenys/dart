import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Immutable training entity.
final class Training {
  /// Creates a training record.
  const Training({
    required this.id,
    required this.date,
    required this.activity,
    required this.durationMinutes,
    required this.distanceKilometers,
    required this.heartRate,
  });

  /// Identifier of the training.
  final String id;

  /// Date of the training.
  final DateTime date;

  /// Physical activity type.
  final String activity;

  /// Duration in minutes.
  final int durationMinutes;

  /// Distance in kilometres.
  final double distanceKilometers;

  /// Average heart rate.
  final int heartRate;

  /// Creates a training from JSON with explicit runtime casts.
  factory Training.fromJson(Map<String, Object?> json) {
    final dateText = json['date'] as String;
    final date = DateTime.tryParse(dateText);
    if (date == null || date.toIso8601String().substring(0, 10) != dateText) {
      throw FormatException('Некоректна дата: $dateText');
    }
    return Training(
      id: json['id'] as String,
      date: date,
      activity: json['activity'] as String,
      durationMinutes: json['durationMinutes'] as int,
      distanceKilometers: (json['distanceKilometers'] as num).toDouble(),
      heartRate: json['heartRate'] as int,
    ).validated();
  }

  /// Converts this entity to a JSON-compatible map.
  Map<String, Object> toJson() => <String, Object>{
    'id': id,
    'date': date.toIso8601String().substring(0, 10),
    'activity': activity,
    'durationMinutes': durationMinutes,
    'distanceKilometers': distanceKilometers,
    'heartRate': heartRate,
  };

  /// Checks domain ranges and returns this object.
  Training validated() {
    if (id.isEmpty || activity.isEmpty)
      throw const FormatException('id і activity обов’язкові.');
    if (durationMinutes <= 0 || durationMinutes > 600)
      throw const FormatException('Некоректна тривалість.');
    if (distanceKilometers < 0 || distanceKilometers > 300)
      throw const FormatException('Некоректна дистанція.');
    if (heartRate < 40 || heartRate > 230)
      throw const FormatException('Некоректний пульс.');
    return this;
  }
}

/// Contract for asynchronous training storage.
abstract interface class TrainingRepository {
  /// Lists all items, optionally filtering by [activity].
  Future<List<Training>> list({String? activity});

  /// Finds an item by [id].
  Future<Training?> find(String id);

  /// Stores [item].
  Future<void> save(Training item);
}

/// In-memory implementation used by the app, server and tests.
final class MemoryTrainingRepository implements TrainingRepository {
  /// Creates a repository seeded with [items].
  MemoryTrainingRepository([Iterable<Training> items = const <Training>[]]) {
    for (final item in items) {
      _items[item.id] = item;
    }
  }
  final Map<String, Training> _items = <String, Training>{};

  @override
  Future<Training?> find(String id) async => _items[id];

  @override
  Future<List<Training>> list({String? activity}) async => _items.values
      .where((item) => activity == null || item.activity == activity)
      .toList();

  @override
  Future<void> save(Training item) async {
    _items[item.id] = item.validated();
  }
}

/// JSON file storage for training items.
final class JsonTrainingStore {
  /// Creates storage at [filePath].
  JsonTrainingStore(this.filePath);

  /// Full JSON file path.
  final String filePath;

  /// Loads items, treating a missing file as an empty collection.
  Future<List<Training>> load() async {
    final file = File(filePath);
    if (!await file.exists()) return <Training>[];
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! List<Object?>)
      throw const FormatException('JSON має бути масивом.');
    return decoded.map((item) {
      if (item is! Map<String, Object?>)
        throw const FormatException('Елемент JSON має бути об’єктом.');
      return Training.fromJson(item);
    }).toList();
  }

  /// Saves [items] in UTF-8 JSON format.
  Future<void> save(Iterable<Training> items) async {
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert(items.map((item) => item.toJson()).toList()),
    );
  }

  /// Streams text lines without loading the complete file into memory.
  Stream<String> readLines(String path) =>
      File(p.normalize(path))
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter());
}

/// Model received from an external REST API.
final class RemoteTip {
  /// Creates a remote tip.
  const RemoteTip(this.text, this.author);

  /// Tip content.
  final String text;

  /// Tip author.
  final String author;

  /// Creates a tip from a DummyJSON quote object.
  factory RemoteTip.fromJson(Map<String, Object?> json) {
    final text = json['quote'];
    final author = json['author'];
    if (text is! String || author is! String) {
      throw const FormatException('Відповідь API не містить quote та author.');
    }
    return RemoteTip(text, author);
  }
}

/// Default address of the public API used by the `tip` command.
const defaultTipUrl = 'https://dummyjson.com/quotes/random';

/// Client for REST API requests; a supplied [http.Client] makes it testable.
final class TipClient {
  /// Creates the client with [client].
  TipClient(this._client);
  final http.Client _client;

  /// Gets a JSON tip from [uri], checking network, status and body errors.
  Future<RemoteTip> fetch(Uri uri) async {
    final response = await _client.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Очікується JSON-об’єкт.');
    }
    return RemoteTip.fromJson(decoded);
  }

  /// Releases HTTP resources.
  void close() => _client.close();
}

/// Builds the parser for console commands.
ArgParser buildCliParser() => ArgParser()
  ..addFlag('help', abbr: 'h', negatable: false)
  ..addOption('file', defaultsTo: p.join('data', 'trainings.json'))
  ..addOption('activity')
  ..addOption('duration')
  ..addOption('distance')
  ..addOption('heart-rate')
  ..addOption('id')
  ..addOption('import-file')
  ..addOption('tip-url', defaultsTo: defaultTipUrl);

/// Runs list, add or import commands and returns a process exit code.
Future<int> runCli(
  List<String> arguments, {
  void Function(String) writeOutput = print,
  void Function(String) writeError = _stderr,
}) async {
  final parser = buildCliParser();
  late ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (error) {
    writeError(error.message);
    return 64;
  }
  if (args['help'] as bool || args.rest.isEmpty) {
    writeOutput(parser.usage);
    return 0;
  }
  try {
    if (args.rest.first == 'tip') {
      final client = http.Client();
      final tipClient = TipClient(client);
      try {
        final uri = Uri.parse(args['tip-url'] as String);
        final tip = await tipClient.fetch(uri);
        writeOutput('Порада від ${tip.author}: ${tip.text}');
      } finally {
        tipClient.close();
      }
      return 0;
    }

    final store = JsonTrainingStore(args['file'] as String);
    final repository = MemoryTrainingRepository(await store.load());
    switch (args.rest.first) {
      case 'list':
        for (final item in await repository.list(
          activity: args['activity'] as String?,
        )) {
          writeOutput('${item.id} | ${item.activity}');
        }
      case 'add':
        final activity = args['activity'] as String?;
        final duration = int.tryParse(args['duration'] as String? ?? '');
        final distance = double.tryParse(args['distance'] as String? ?? '');
        final heartRate = int.tryParse(args['heart-rate'] as String? ?? '');
        if (activity == null ||
            duration == null ||
            distance == null ||
            heartRate == null)
          throw const FormatException(
            'Потрібні --activity, --duration, --distance, --heart-rate.',
          );
        final now = DateTime.now();
        final item = Training(
          id: args['id'] as String? ?? now.microsecondsSinceEpoch.toString(),
          date: now,
          activity: activity,
          durationMinutes: duration,
          distanceKilometers: distance,
          heartRate: heartRate,
        ).validated();
        await repository.save(item);
        await store.save(await repository.list());
        writeOutput('Додано: ${item.id}');
      case 'import':
        final source = args['import-file'] as String?;
        if (source == null)
          throw const FormatException('Для import потрібна --import-file.');
        var count = 0;
        await for (final line in store.readLines(source)) {
          final fields = line.split(';');
          if (fields.length != 5) continue;
          await repository.save(
            Training.fromJson(<String, Object?>{
              'id': '${fields[0]}-${fields[1]}',
              'date': fields[0],
              'activity': fields[1],
              'durationMinutes': int.parse(fields[2]),
              'distanceKilometers': double.parse(fields[3]),
              'heartRate': int.parse(fields[4]),
            }),
          );
          count++;
        }
        await store.save(await repository.list());
        writeOutput('Імпортовано: $count');
      default:
        throw FormatException('Невідома команда: ${args.rest.first}');
    }
  } on FileSystemException catch (error) {
    writeError('Помилка файлу: $error');
    return 74;
  } on SocketException catch (error) {
    writeError('Помилка мережі (SocketException): ${error.message}');
    return 69;
  } on http.ClientException catch (error) {
    writeError('Помилка HTTP-клієнта (ClientException): ${error.message}');
    return 69;
  } on HttpException catch (error) {
    writeError('Помилка відповіді API (HTTP): ${error.message}');
    return 69;
  } on FormatException catch (error) {
    writeError('Помилка даних: ${error.message}');
    return 65;
  }
  return 0;
}

void _stderr(String message) => stderr.writeln(message);

const _jsonHeaders = <String, String>{
  'content-type': 'application/json; charset=utf-8',
};

/// Builds a shelf router with list, get-one and create routes.
Router buildRouter(TrainingRepository repository) {
  final router = Router();
  router.get('/items', (Request request) async {
    final items = await repository.list(
      activity: request.url.queryParameters['activity'],
    );
    return Response.ok(
      jsonEncode(items.map((item) => item.toJson()).toList()),
      headers: _jsonHeaders,
    );
  });
  router.get('/items/<id>', (Request request, String id) async {
    final item = await repository.find(id);
    return item == null
        ? Response.notFound(
            jsonEncode(<String, String>{'error': 'Не знайдено'}),
            headers: _jsonHeaders,
          )
        : Response.ok(jsonEncode(item.toJson()), headers: _jsonHeaders);
  });
  router.post('/items', (Request request) async {
    try {
      final decoded = jsonDecode(await request.readAsString());
      if (decoded is! Map<String, Object?>)
        throw const FormatException('Очікується JSON-об’єкт.');
      final item = Training.fromJson(decoded);
      await repository.save(item);
      return Response(
        201,
        body: jsonEncode(item.toJson()),
        headers: _jsonHeaders,
      );
    } on FormatException catch (error) {
      return Response.badRequest(
        body: jsonEncode(<String, String>{'error': error.message}),
        headers: _jsonHeaders,
      );
    } on TypeError {
      return Response.badRequest(
        body: jsonEncode(<String, String>{'error': 'Невірна структура JSON.'}),
        headers: _jsonHeaders,
      );
    }
  });
  return router;
}

/// Adds request logging middleware around the router.
Handler loggedHandler(TrainingRepository repository) => const Pipeline()
    .addMiddleware(logRequests())
    .addHandler(buildRouter(repository).call);
