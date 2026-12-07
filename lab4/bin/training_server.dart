import 'dart:io';

import 'package:lab4_training_diary/lab4_training_diary.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final server = await shelf_io.serve(
    loggedHandler(MemoryTrainingRepository()),
    InternetAddress.anyIPv4,
    8080,
  );
  stdout.writeln('http://${server.address.host}:${server.port}');
}
