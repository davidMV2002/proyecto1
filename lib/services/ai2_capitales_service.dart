import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;

enum EstadoPeticionTipo { enCola, enCurso, terminada, fallida }

class CapitalRemota {
  const CapitalRemota({required this.pais, required this.capital});

  final String pais;
  final String capital;
}

class MedicionRespuesta {
  const MedicionRespuesta({
    required this.duracionPeticion,
    required this.duracionDecodificacionPrincipal,
    required this.duracionDecodificacion,
    required this.duracionTotal,
    required this.bytesRespuesta,
    required this.cantidadItems,
    required this.isolate,
  });

  final Duration duracionPeticion;
  final Duration duracionDecodificacionPrincipal;
  final Duration duracionDecodificacion;
  final Duration duracionTotal;
  final int bytesRespuesta;
  final int cantidadItems;
  final bool isolate;
}

class EstadoPeticion {
  const EstadoPeticion({
    required this.id,
    required this.recurso,
    required this.estado,
    required this.intento,
    this.error,
    this.duracion,
  });

  final String id;
  final String recurso;
  final EstadoPeticionTipo estado;
  final int intento;
  final String? error;
  final Duration? duracion;
}

class ResultadoPool {
  const ResultadoPool({
    required this.concurrencia,
    required this.duracionTotal,
    required this.completadas,
    required this.fallidas,
    required this.peticiones,
  });

  final int concurrencia;
  final Duration duracionTotal;
  final int completadas;
  final int fallidas;
  final List<EstadoPeticion> peticiones;
}

class ResultadoDeduplicacion {
  const ResultadoDeduplicacion({
    required this.ejecuciones,
    required this.llamadasSinDeduplicar,
    required this.llamadasDeduplicadas,
    required this.duplicadasAntes,
    required this.duplicadasDespues,
    required this.duracionTotal,
  });

  final int ejecuciones;
  final int llamadasSinDeduplicar;
  final int llamadasDeduplicadas;
  final int duplicadasAntes;
  final int duplicadasDespues;
  final Duration duracionTotal;
}

class RegistroPeticion {
  const RegistroPeticion({
    required this.id,
    required this.origen,
    required this.prioridad,
    required this.creadoEn,
    required this.estado,
    required this.mensaje,
  });

  final String id;
  final String origen;
  final int prioridad;
  final DateTime creadoEn;
  final String estado;
  final String mensaje;
}

class _PaisApi {
  const _PaisApi({required this.pais, required this.capital});

  final String pais;
  final String capital;
}

class _RespuestaApi {
  const _RespuestaApi(this.cantidadItems, this.microsegundosDecodificacion);

  final int cantidadItems;
  final int microsegundosDecodificacion;
}

class _TrabajoPrioridad {
  const _TrabajoPrioridad({
    required this.id,
    required this.pais,
    required this.origen,
    required this.prioridad,
  });

  final String id;
  final String pais;
  final String origen;
  final int prioridad;
}

/// Práctica de red con countries.dev y el conjunto público de países de
/// mledoze/countries. Las peticiones HTTP esperan con await; el JSON grande se
/// analiza en un isolate que termina al devolver el resultado.
class Ai2CapitalesService {
  Ai2CapitalesService({http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  static final Uri _urlCapitales = Uri.https('countries.dev', '/countries', {
    'fields': 'name,capital',
  });
  static final Uri _urlRespuestaGrande = Uri.https(
    'raw.githubusercontent.com',
    '/mledoze/countries/master/countries.json',
  );
  static const _maximoReintentos = 3;
  static const _limiteMuestra = 20;
  final http.Client _cliente;
  final Map<String, Future<CapitalRemota>> _peticionesEnCurso = {};
  int _secuenciaId = 0;
  int _llamadasFisicas = 0;

  /// Compara jsonDecode en el hilo de UI e isolate, aparte de la descarga.
  Future<MedicionRespuesta> medirRespuestaGrande() async {
    final relojPeticion = Stopwatch()..start();
    final respuesta = await _cliente
        .get(_urlRespuestaGrande, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    relojPeticion.stop();
    _comprobarRespuesta(respuesta);

    // UTF-8 se convierte antes de cronometrar jsonDecode para que la medida
    // de decodificación represente específicamente el análisis JSON.
    final jsonTexto = utf8.decode(respuesta.bodyBytes);
    final relojPrincipal = Stopwatch()..start();
    final jsonEnInterfaz = jsonDecode(jsonTexto);
    relojPrincipal.stop();
    _comprobarListaRespuesta(jsonEnInterfaz);

    final relojIsolate = Stopwatch()..start();
    final resultado = await Isolate.run(() => _decodificarRespuesta(jsonTexto));
    relojIsolate.stop();
    return MedicionRespuesta(
      duracionPeticion: relojPeticion.elapsed,
      duracionDecodificacionPrincipal: relojPrincipal.elapsed,
      duracionDecodificacion: Duration(
        microseconds: resultado.microsegundosDecodificacion,
      ),
      duracionTotal: relojIsolate.elapsed,
      bytesRespuesta: respuesta.bodyBytes.length,
      cantidadItems: resultado.cantidadItems,
      isolate: true,
    );
  }

  /// Descarga una lista de capitales en un pool con límite K y reintentos.
  /// Cada llamada procesa veinte países; la opción añade un recurso inválido
  /// para observar los tres intentos y el estado final fallido.
  Future<ResultadoPool> ejecutarPool({
    required int concurrencia,
    required void Function(EstadoPeticion) onEstado,
    bool provocarFallo = true,
  }) async {
    if (![1, 4, 8, 16].contains(concurrencia)) {
      throw ArgumentError.value(
        concurrencia,
        'concurrencia',
        'Usa 1, 4, 8 o 16.',
      );
    }
    final capitales = await _obtenerCapitales();
    final muestra = capitales.take(_limiteMuestra).toList();
    final trabajos = <_PaisApi>[
      ...muestra,
      if (provocarFallo)
        const _PaisApi(pais: '__recurso_inexistente_ai2__', capital: ''),
    ];
    final estados = List<EstadoPeticion>.generate(
      trabajos.length,
      (i) => EstadoPeticion(
        id: _nuevoId('pool'),
        recurso: trabajos[i].pais,
        estado: EstadoPeticionTipo.enCola,
        intento: 0,
      ),
    );
    for (final estado in estados) {
      onEstado(estado);
    }
    var cursor = 0;
    var completadas = 0;
    var fallidas = 0;
    final reloj = Stopwatch()..start();
    Future<void> trabajador() async {
      while (true) {
        final indice = cursor++;
        if (indice >= trabajos.length) return;
        final inicio = Stopwatch()..start();
        var exito = false;
        String? errorFinal;
        for (var intento = 1; intento <= _maximoReintentos; intento++) {
          estados[indice] = EstadoPeticion(
            id: estados[indice].id,
            recurso: trabajos[indice].pais,
            estado: EstadoPeticionTipo.enCurso,
            intento: intento,
          );
          onEstado(estados[indice]);
          try {
            await _obtenerCapital(trabajos[indice].pais);
            exito = true;
            break;
          } catch (error) {
            errorFinal = error.toString();
            if (intento < _maximoReintentos) {
              estados[indice] = EstadoPeticion(
                id: estados[indice].id,
                recurso: trabajos[indice].pais,
                estado: EstadoPeticionTipo.enCola,
                intento: intento,
                error: errorFinal,
              );
              onEstado(estados[indice]);
              await Future<void>.delayed(
                Duration(milliseconds: 250 * (1 << (intento - 1))),
              );
            }
          }
        }
        inicio.stop();
        estados[indice] = EstadoPeticion(
          id: estados[indice].id,
          recurso: trabajos[indice].pais,
          estado: exito
              ? EstadoPeticionTipo.terminada
              : EstadoPeticionTipo.fallida,
          intento: estados[indice].intento,
          error: errorFinal,
          duracion: inicio.elapsed,
        );
        onEstado(estados[indice]);
        if (exito) {
          completadas++;
        } else {
          fallidas++;
        }
      }
    }

    await Future.wait(List.generate(concurrencia, (_) => trabajador()));
    reloj.stop();
    return ResultadoPool(
      concurrencia: concurrencia,
      duracionTotal: reloj.elapsed,
      completadas: completadas,
      fallidas: fallidas,
      peticiones: List.unmodifiable(estados),
    );
  }

  /// Ejecuta 100 pares de peticiones simultáneas al mismo país antes y después
  /// de compartir Future en curso. Solo cuenta llamadas HTTP físicas.
  Future<ResultadoDeduplicacion> compararDeduplicacion({
    int ejecuciones = 100,
  }) async {
    if (ejecuciones < 1 || ejecuciones > 100) {
      throw ArgumentError.value(
        ejecuciones,
        'ejecuciones',
        'El rango es 1–100.',
      );
    }
    final pais = (await _obtenerCapitales()).first.pais;
    final reloj = Stopwatch()..start();
    final antesInicial = _llamadasFisicas;
    for (var i = 0; i < ejecuciones; i++) {
      await Future.wait([_obtenerCapital(pais), _obtenerCapital(pais)]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    final llamadasSinDeduplicar = _llamadasFisicas - antesInicial;

    final despuesInicial = _llamadasFisicas;
    for (var i = 0; i < ejecuciones; i++) {
      await Future.wait([
        _obtenerCapitalCompartido(pais),
        _obtenerCapitalCompartido(pais),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    reloj.stop();
    final llamadasDeduplicadas = _llamadasFisicas - despuesInicial;
    return ResultadoDeduplicacion(
      ejecuciones: ejecuciones,
      llamadasSinDeduplicar: llamadasSinDeduplicar,
      llamadasDeduplicadas: llamadasDeduplicadas,
      duplicadasAntes: llamadasSinDeduplicar - ejecuciones,
      duplicadasDespues: llamadasDeduplicadas - ejecuciones,
      duracionTotal: reloj.elapsed,
    );
  }

  /// Mantiene nuevas solicitudes de usuario mientras vacía la sincronización.
  /// Tras tres peticiones prioritarias consecutivas se atiende una de fondo.
  Future<void> demostrarPrioridad({
    required void Function(RegistroPeticion) onRegistro,
  }) async {
    final paises = (await _obtenerCapitales())
        .take(8)
        .map((p) => p.pais)
        .toList();
    final colaUsuario = <_TrabajoPrioridad>[];
    final colaFondo = <_TrabajoPrioridad>[];
    var secuencia = 0;
    for (var i = 0; i < 6; i++) {
      colaFondo.add(
        _TrabajoPrioridad(
          id: _nuevoId('fondo'),
          pais: paises[i % paises.length],
          origen: 'sincronización',
          prioridad: 0,
        ),
      );
    }
    for (var i = 0; i < 12; i++) {
      colaUsuario.add(
        _TrabajoPrioridad(
          id: _nuevoId('usuario'),
          pais: paises[(i + 1) % paises.length],
          origen: 'usuario',
          prioridad: 1,
        ),
      );
    }
    for (final trabajo in [...colaFondo, ...colaUsuario]) {
      onRegistro(_registro(trabajo, 'en cola', 'Añadida a la cola.'));
    }

    var consecutivasUsuario = 0;
    while (colaFondo.isNotEmpty || colaUsuario.isNotEmpty) {
      final atenderFondo =
          colaFondo.isNotEmpty &&
          (colaUsuario.isEmpty || consecutivasUsuario >= 3);
      final trabajo = atenderFondo
          ? colaFondo.removeAt(0)
          : colaUsuario.removeAt(0);
      if (atenderFondo) {
        consecutivasUsuario = 0;
      } else {
        consecutivasUsuario++;
      }
      final cronologia = DateTime.now();
      onRegistro(
        _registro(
          trabajo,
          'en curso',
          'Lanzada en ${cronologia.toIso8601String()}.',
        ),
      );
      try {
        await _obtenerCapital(trabajo.pais);
        onRegistro(_registro(trabajo, 'terminada', 'Respuesta recibida.'));
      } catch (error) {
        onRegistro(_registro(trabajo, 'fallida', error.toString()));
      }
      if (!atenderFondo && colaFondo.isNotEmpty) {
        final nuevoUsuario = _TrabajoPrioridad(
          id: _nuevoId('usuario'),
          pais: paises[secuencia % paises.length],
          origen: 'usuario',
          prioridad: 1,
        );
        secuencia++;
        colaUsuario.add(nuevoUsuario);
        onRegistro(
          _registro(
            nuevoUsuario,
            'en cola',
            'Nueva solicitud recibida durante la sincronización.',
          ),
        );
      }
    }
  }

  void cerrar() => _cliente.close();

  RegistroPeticion _registro(
    _TrabajoPrioridad trabajo,
    String estado,
    String mensaje,
  ) => RegistroPeticion(
    id: trabajo.id,
    origen: trabajo.origen,
    prioridad: trabajo.prioridad,
    creadoEn: DateTime.now(),
    estado: estado,
    mensaje: '${trabajo.pais}: $mensaje',
  );

  String _nuevoId(String prefijo) => '$prefijo-${++_secuenciaId}';

  Future<List<_PaisApi>> _obtenerCapitales() async {
    final respuesta = await _cliente
        .get(_urlCapitales, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    _comprobarRespuesta(respuesta);
    final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
    if (json is! List) {
      throw const FormatException(
        'countries.dev no devolvió una lista de países.',
      );
    }
    return json
        .whereType<Map<String, dynamic>>()
        .map((item) => _leerPais(item))
        .whereType<_PaisApi>()
        .toList();
  }

  Future<CapitalRemota> _obtenerCapital(String pais) async {
    _llamadasFisicas++;
    final uri = Uri.https('countries.dev', '/name/$pais', {
      'fields': 'name,capital',
    });
    final respuesta = await _cliente
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));
    _comprobarRespuesta(respuesta);
    final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
    if (json is! List) {
      throw const FormatException(
        'countries.dev no devolvió una lista de resultados.',
      );
    }
    final paises = json
        .whereType<Map<String, dynamic>>()
        .map(_leerPais)
        .whereType<_PaisApi>();
    for (final resultado in paises) {
      if (resultado.pais.toLowerCase() == pais.toLowerCase()) {
        return CapitalRemota(pais: resultado.pais, capital: resultado.capital);
      }
    }
    throw const FormatException(
      'countries.dev no encontró el país exacto solicitado.',
    );
  }

  Future<CapitalRemota> _obtenerCapitalCompartido(String pais) {
    return _peticionesEnCurso.putIfAbsent(pais, () {
      final futuro = _obtenerCapital(pais);
      unawaited(
        futuro.then<void>(
          (_) {
            _peticionesEnCurso.remove(pais);
          },
          onError: (Object _, StackTrace __) {
            _peticionesEnCurso.remove(pais);
          },
        ),
      );
      return futuro;
    });
  }

  void _comprobarRespuesta(http.Response respuesta) {
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpExceptionAi2('HTTP ${respuesta.statusCode}');
    }
  }

  static _PaisApi? _leerPais(Map<String, dynamic> item) {
    final nombre = item['name'];
    final capital = item['capital'];
    if (nombre is String &&
        nombre.trim().isNotEmpty &&
        capital is String &&
        capital.trim().isNotEmpty) {
      return _PaisApi(pais: nombre.trim(), capital: capital.trim());
    }
    return null;
  }

  static _RespuestaApi _decodificarRespuesta(String texto) {
    final reloj = Stopwatch()..start();
    final json = jsonDecode(texto);
    reloj.stop();
    _comprobarListaRespuesta(json);
    return _RespuestaApi(_cantidadElementos(json), reloj.elapsedMicroseconds);
  }

  static void _comprobarListaRespuesta(Object? json) {
    if (json is! List) {
      throw const FormatException(
        'La respuesta grande no tiene el formato esperado.',
      );
    }
  }

  static int _cantidadElementos(Object? json) => (json as List).length;
}

class HttpExceptionAi2 implements Exception {
  const HttpExceptionAi2(this.message);
  final String message;

  @override
  String toString() => message;
}
