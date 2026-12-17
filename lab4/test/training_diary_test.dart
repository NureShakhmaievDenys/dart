import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab4_training_diary/lab4_training_diary.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

Training sample([String id = 't1']) => Training(
  id: id,
  date: DateTime(2026, 10, 2),
  activity: 'біг',
  durationMinutes: 42,
  distanceKilometers: 7.2,
  heartRate: 148,
);

void main() {
  late MemoryTrainingRepository repository;

  setUp(() {
    repository = MemoryTrainingRepository(<Training>[sample()]);
  });

  group('model and repository', () {
    test('JSON round trip preserves fields', () {
      expect(Training.fromJson(sample().toJson()).toJson(), sample().toJson());
    });
    test('invalid heart rate throws', () {
      expect(
        () => Training.fromJson(<String, Object?>{
          'id': 'x',
          'date': '2026-10-02',
          'activity': 'біг',
          'durationMinutes': 1,
          'distanceKilometers': 0,
          'heartRate': 10,
        }),
        throwsFormatException,
      );
    });
    test('find returns saved item', () async {
      expect(await repository.find('t1'), isNotNull);
    });
    test('activity filter selects matching item', () async {
      expect(await repository.list(activity: 'плавання'), isEmpty);
    });
    test('save replaces item with same id', () async {
      await repository.save(sample());
      expect((await repository.list()).length, 1);
    });
  });

  group('storage and CLI', () {
    test('JSON storage saves and loads data', () async {
      final dir = await Directory.systemTemp.createTemp('lab4');
      final store = JsonTrainingStore(
        '${dir.path}${Platform.pathSeparator}data.json',
      );
      await store.save(<Training>[sample()]);
      expect((await store.load()).single.id, 't1');
      await dir.delete(recursive: true);
    });
    test('parser has required options', () {
      final usage = buildCliParser().usage;
      expect(usage, contains('--activity'));
      expect(usage, contains('--file'));
    });
    test('help command returns success', () async {
      expect(
        await runCli(
          <String>['--help'],
          writeOutput: (_) {},
          writeError: (_) {},
        ),
        0,
      );
    });
    test('add without options returns data error', () async {
      expect(
        await runCli(<String>['add'], writeOutput: (_) {}, writeError: (_) {}),
        65,
      );
    });
  });

  group('HTTP handlers', () {
    test('GET items returns JSON list', () async {
      final response = await buildRouter(repository)
          .call(Request('GET', Uri.parse('http://localhost/items')));
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], contains('application/json'));
    });
    test('GET missing item returns 404', () async {
      expect(
        (await buildRouter(repository)
                .call(Request('GET', Uri.parse('http://localhost/items/no'))))
            .statusCode,
        404,
      );
    });
    test('POST valid JSON returns 201', () async {
      final body = jsonEncode(sample('t2').toJson());
      final response = await buildRouter(
        repository,
      ).call(Request('POST', Uri.parse('http://localhost/items'), body: body));
      expect(response.statusCode, 201);
    });
    test('POST invalid JSON returns 400', () async {
      final response = await buildRouter(repository).call(
        Request('POST', Uri.parse('http://localhost/items'), body: '{bad'),
      );
      expect(response.statusCode, 400);
    });
  });

  group('external REST client', () {
    test('TipClient parses a successful MockClient response', () async {
      final client = MockClient(
        (_) async => http.Response.bytes(
          utf8.encode('{"quote":"Рухайся","author":"Тренер"}'),
          200,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        ),
      );
      final tipClient = TipClient(client);

      final tip = await tipClient.fetch(Uri.parse(defaultTipUrl));

      expect(tip.text, 'Рухайся');
      expect(tip.author, 'Тренер');
      tipClient.close();
    });

    test('TipClient reports a non-success HTTP status', () async {
      final client = MockClient((_) async => http.Response('not found', 404));
      final tipClient = TipClient(client);

      expect(
        () => tipClient.fetch(Uri.parse(defaultTipUrl)),
        throwsA(isA<HttpException>()),
      );
      tipClient.close();
    });

    test('TipClient reports malformed API JSON', () async {
      final client = MockClient((_) async => http.Response('{bad', 200));
      final tipClient = TipClient(client);

      expect(
        () => tipClient.fetch(Uri.parse(defaultTipUrl)),
        throwsFormatException,
      );
      tipClient.close();
    });
  });
}
