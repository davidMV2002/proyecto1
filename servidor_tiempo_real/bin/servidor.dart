import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// El aislamiento permite decodificar cada conexión sin bloquear la sala.
Map<String, dynamic>? decodificarAviso(String entrada) {
  try {
    final datos = jsonDecode(entrada);
    return datos is Map<String, dynamic> ? datos : null;
  } on FormatException {
    return null;
  }
}

Future<Map<String, dynamic>?> decodificarEnIsolate(String entrada) =>
    Isolate.run(() => decodificarAviso(entrada));

/// Servidor local de avisos. Los alias son de demostración y no autentican usuarios.
class SalaAvisos {
  final _clientes = <WebSocketChannel, String>{};
  final _historial = <Map<String, dynamic>>[];
  int _secuencia = 0;

  void _enviar(WebSocketChannel cliente, Map<String, dynamic> datos) {
    try {
      cliente.sink.add(jsonEncode(datos));
    } catch (_) {
      // La conexión puede haberse cerrado entre dos avisos.
    }
  }

  void _difundir(Map<String, dynamic> datos) {
    for (final cliente in _clientes.keys.toList()) {
      _enviar(cliente, datos);
    }
  }

  void _presencia() => _difundir({'tipo': 'presencia', 'conectados': _clientes.length});

  void conectar(WebSocketChannel canal, String? protocolo) {
    // Cada conexión debe presentar su alias antes de enviar mensajes.
    final espera = Timer(const Duration(seconds: 10), () {
      if (!_clientes.containsKey(canal)) unawaited(canal.sink.close(1008, 'Falta alias'));
    });
    final envios = <DateTime>[];
    final tramas = <DateTime>[];

    void cerrar() {
      espera.cancel();
      if (_clientes.remove(canal) != null) _presencia();
    }

    // asyncMap conserva el orden de cada cliente. Otros clientes siguen activos
    // mientras un isolate decodifica el mensaje.
    canal.stream.asyncMap((entrada) async {
      if (entrada is! String || entrada.length > 2048) {
        unawaited(canal.sink.close(1009, 'Mensaje demasiado grande'));
        return null;
      }
      // Limita también las tramas inválidas antes de crear un isolate.
      final ahora = DateTime.now().toUtc();
      tramas.removeWhere((fecha) => ahora.difference(fecha) > const Duration(seconds: 10));
      if (tramas.length >= 15) {
        unawaited(canal.sink.close(1008, 'Demasiadas tramas'));
        return null;
      }
      tramas.add(ahora);
      return decodificarEnIsolate(entrada);
    }).listen((datos) {
      if (datos == null) return;
      if (!_clientes.containsKey(canal)) {
        final alias = datos['alias'];
        if (datos['tipo'] != 'hola' || alias is! String ||
            alias.trim().isEmpty || alias.trim().length > 24) {
          unawaited(canal.sink.close(1008, 'Alias inválido'));
          return;
        }
        espera.cancel();
        _clientes[canal] = alias.trim();
        // Al reconectar, el cliente recupera los últimos avisos.
        _enviar(canal, {'tipo': 'historial', 'mensajes': _historial, 'conectados': _clientes.length});
        _presencia();
        return;
      }
      if (datos['tipo'] != 'aviso') return;
      final texto = datos['texto'];
      if (texto is! String || texto.trim().isEmpty || texto.trim().length > 300) return;
      final ahora = DateTime.now().toUtc();
      envios.removeWhere((fecha) => ahora.difference(fecha) > const Duration(seconds: 10));
      if (envios.length >= 5) {
        _enviar(canal, {'tipo': 'error', 'mensaje': 'Espera unos segundos antes de enviar más avisos.'});
        return;
      }
      envios.add(ahora);
      // El alias se toma de la conexión, nunca del contenido del aviso.
      final aviso = <String, dynamic>{
        'tipo': 'mensaje', 'id': ++_secuencia, 'alias': _clientes[canal],
        'texto': texto.trim(), 'fecha': ahora.toIso8601String(),
      };
      _historial.add(aviso);
      if (_historial.length > 50) _historial.removeAt(0);
      _difundir(aviso);
    }, onDone: cerrar, onError: (Object _) => cerrar(), cancelOnError: true);
  }
}

Future<void> main() async {
  final sala = SalaAvisos();
  final ws = webSocketHandler(sala.conectar, pingInterval: const Duration(seconds: 20));
  FutureOr<Response> handler(Request request) {
    if (request.url.path == 'salud') {
      return Response.ok(jsonEncode({'estado': 'ok'}), headers: {'content-type': 'application/json'});
    }
    if (request.url.path == 'ws') return ws(request);
    return Response.notFound('Ruta no encontrada.');
  }

  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final puerto = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8088;
  final servidor = await shelf_io.serve(handler, host, puerto);
  stdout.writeln('Avisos disponibles en ws://$host:${servidor.port}/ws');
}
