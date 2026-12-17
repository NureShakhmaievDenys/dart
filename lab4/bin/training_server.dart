import 'dart:io';

import 'package:lab4_training_diary/lab4_training_diary.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final store = JsonTrainingStore(p.join('data', 'trainings.json'));
  final repository = MemoryTrainingRepository(await store.load());
  final server = await shelf_io.serve(
    loggedHandler(repository),
    InternetAddress.anyIPv4,
    8080,
  );
  stdout.writeln('http://${server.address.host}:${server.port}');
}
