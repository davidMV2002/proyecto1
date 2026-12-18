import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Datos de un país recibidos de la API pública.
class PaisApi {
  const PaisApi({required this.nombre, this.capital, this.poblacion});

  final String nombre;
  final String? capital;
  final int? poblacion;

  /// Convierte un objeto JSON en un país y valida su nombre.
  factory PaisApi.fromJson(Map<String, dynamic> json) {
    final nombre = json['name'];
    final capital = json['capital'];
    final poblacion = json['population'];
    if (nombre is! String || nombre.trim().isEmpty) {
      throw const FormatException('El país no tiene nombre válido.');
    }
    return PaisApi(
      nombre: nombre.trim(),
      capital: capital is String && capital.trim().isNotEmpty
          ? capital.trim()
          : null,
      // Algunas fuentes pueden omitir la población.
      poblacion: poblacion is int && poblacion >= 0 ? poblacion : null,
    );
  }
}

/// Error que puede mostrarse al usuario de la consulta.
class PaisApiException implements Exception {
  const PaisApiException(this.mensaje, {this.temporal = false});

  final String mensaje;
  final bool temporal;

  @override
  String toString() => mensaje;
}

/// Consulta países mediante HTTPS. La dirección se configura al arrancar.
class PaisApiService {
  const PaisApiService();

  static const _baseUrl = String.fromEnvironment('COUNTRIES_API_BASE_URL');
  static const _timeout = Duration(seconds: 8);

  Future<List<PaisApi>> obtenerPaises() async {
    final base = Uri.tryParse(_baseUrl);
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const PaisApiException(
        'Configura COUNTRIES_API_BASE_URL con una dirección HTTPS.',
      );
    }
    final uri = base.replace(
      pathSegments: [
        ...base.pathSegments.where((segmento) => segmento.isNotEmpty),
        'countries',
      ],
      queryParameters: const {'fields': 'name,capital,population'},
    );

    // GET es seguro de repetir. Solo se reintentan fallos temporales.
    for (var intento = 0; intento < 2; intento++) {
      final cliente = http.Client();
      try {
        final respuesta = await cliente
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(_timeout);
        if (respuesta.statusCode == 408 ||
            respuesta.statusCode == 429 ||
            respuesta.statusCode >= 500) {
          throw const PaisApiException(
            'El servicio no está disponible temporalmente.',
            temporal: true,
          );
        }
        if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
          throw PaisApiException('La API respondió con HTTP ${respuesta.statusCode}.');
        }
        final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
        if (json is! List) {
          throw const FormatException('Se esperaba una lista de países.');
        }
        return json
            .whereType<Map<String, dynamic>>()
            .map(PaisApi.fromJson)
            .toList();
      } on TimeoutException {
        if (intento == 1) {
          throw const PaisApiException('La consulta superó el tiempo de espera.');
        }
      } on http.ClientException {
        if (intento == 1) {
          throw const PaisApiException('No se pudo conectar con la API.');
        }
      } on PaisApiException catch (error) {
        if (!error.temporal || intento == 1) rethrow;
      } on FormatException {
        throw const PaisApiException('La API devolvió datos con un formato inesperado.');
      } finally {
        cliente.close();
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    throw const PaisApiException('No se pudo completar la consulta.');
  }
}
