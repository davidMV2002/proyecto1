import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Segundo cliente de terminal para demostrar la comunicación simultánea.
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Uso: dart run bin/cliente.dart ALIAS [ws://host:8088/ws]');
    exitCode = 64;
    return;
  }
  final canal = WebSocketChannel.connect(
    Uri.parse(args.length > 1 ? args[1] : 'ws://127.0.0.1:8088/ws'),
  );
  await canal.ready;
  canal.sink.add(jsonEncode({'tipo': 'hola', 'alias': args.first}));
  final salida = canal.stream.listen((dato) => stdout.writeln(dato),
      onError: (Object error) => stderr.writeln('Conexión cerrada: $error'));
  stdout.writeln('Escribe un aviso por línea. Ctrl+C para salir.');
  await for (final linea in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (linea.trim().isNotEmpty) {
      canal.sink.add(jsonEncode({'tipo': 'aviso', 'texto': linea}));
    }
  }
  await salida.cancel();
  await canal.sink.close();
}
