import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Conecta con la sala de avisos y recupera la conexión si se interrumpe.
class TiempoRealService {
  static const _direccion = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'ws://127.0.0.1:8088/ws',
  );

  final _eventos = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get eventos => _eventos.stream;
  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _suscripcion;
  Timer? _reintento;
  String? _alias;
  bool _activo = false;
  bool _listo = false;
  int _intentos = 0;
  int _version = 0;

  void _emitir(Map<String, dynamic> evento) {
    if (!_eventos.isClosed) _eventos.add(evento);
  }

  void conectar(String alias) {
    if (_activo) return;
    _alias = alias.trim();
    if (_alias!.isEmpty || _alias!.length > 24) {
      _emitir({'tipo': 'error', 'mensaje': 'El alias debe tener de 1 a 24 caracteres.'});
      return;
    }
    _activo = true;
    _intentos = 0;
    _abrir(++_version);
  }

  Future<void> _abrir(int version) async {
    if (!_activo || version != _version) return;
    _emitir({'tipo': 'estado', 'estado': 'conectando'});
    WebSocketChannel? canal;
    try {
      canal = WebSocketChannel.connect(Uri.parse(_direccion));
      _canal = canal;
      await canal.ready.timeout(const Duration(seconds: 10));
      if (!_activo || version != _version) {
        await canal.sink.close();
        return;
      }
      final actual = canal;
      _suscripcion = actual.stream.listen((dato) {
        if (_canal != actual || dato is! String) return;
        try {
          final evento = jsonDecode(dato);
          if (evento is! Map<String, dynamic>) return;
          if (evento['tipo'] == 'historial') {
            _listo = true;
            _intentos = 0;
            _emitir({'tipo': 'estado', 'estado': 'conectado'});
          }
          _emitir(evento);
        } on FormatException {
          _emitir({'tipo': 'error', 'mensaje': 'Respuesta del servidor inválida.'});
        }
      }, onError: (Object _) => _perdida(actual, version),
          onDone: () => _perdida(actual, version), cancelOnError: true);
      actual.sink.add(jsonEncode({'tipo': 'hola', 'alias': _alias}));
    } catch (_) {
      if (canal != null) {
        _perdida(canal, version);
      } else if (_activo && version == _version) {
        _programar(version);
      }
    }
  }

  void _perdida(WebSocketChannel canal, int version) {
    if (_canal != canal || !_activo || version != _version) return;
    _canal = null;
    _listo = false;
    final suscripcion = _suscripcion;
    _suscripcion = null;
    if (suscripcion != null) unawaited(suscripcion.cancel());
    unawaited(canal.sink.close().catchError((Object _) {}));
    _programar(version);
  }

  void _programar(int version) {
    _reintento?.cancel();
    final segundos = min(30, 1 << min(_intentos++, 5));
    _emitir({'tipo': 'estado', 'estado': 'reconectando'});
    _reintento = Timer(Duration(seconds: segundos), () => _abrir(version));
  }

  bool enviar(String texto) {
    final canal = _canal;
    if (!_listo || canal == null || texto.trim().isEmpty || texto.trim().length > 300) return false;
    try {
      canal.sink.add(jsonEncode({'tipo': 'aviso', 'texto': texto.trim()}));
      return true;
    } catch (_) {
      _perdida(canal, _version);
      return false;
    }
  }

  Future<void> desconectar() async {
    _activo = false;
    _listo = false;
    _version++;
    _reintento?.cancel();
    final canal = _canal;
    _canal = null;
    await _suscripcion?.cancel();
    _suscripcion = null;
    await canal?.sink.close();
    _emitir({'tipo': 'estado', 'estado': 'desconectado'});
  }

  Future<void> dispose() async {
    await desconectar();
    await _eventos.close();
  }
}
