import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Datos mínimos que necesita la función HTTP para comparar países.
class PaisComparacion {
  final String nombre;
  final int poblacion;

  const PaisComparacion(this.nombre, this.poblacion);

  Map<String, Object> toJson() => {'nombre': nombre, 'poblacion': poblacion};
}

/// Cliente de la función de Firebase. La URL se configura al arrancar Flutter.
class ComparacionPaisesService {
  static const _url = String.fromEnvironment('COMPARAR_PAISES_URL');

  Future<int> comparar(List<PaisComparacion> paises) async {
    if (_url.isEmpty) {
      throw StateError('Falta configurar COMPARAR_PAISES_URL.');
    }
    // Firebase firma el token que el servidor comprobará antes de guardar.
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw StateError('Inicia sesión para comparar países.');
    }
    // Los reintentos conservan el identificador para evitar duplicados.
    final azar = Random.secure();
    final operacionId = List.generate(16, (_) => azar.nextInt(256)
        .toRadixString(16).padLeft(2, '0')).join();
    final cuerpo = jsonEncode({
      'operacion_id': operacionId,
      'paises': paises.map((p) => p.toJson()).toList(),
    });
    late http.Response respuesta;
    for (var intento = 0; ; intento++) {
      try {
        respuesta = await http.post(
          Uri.parse(_url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: cuerpo,
        ).timeout(const Duration(seconds: 30));
        if (respuesta.statusCode < 500 || intento >= 1) break;
      } on TimeoutException {
        if (intento >= 1) rethrow;
      } on http.ClientException {
        if (intento >= 1) rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    if (respuesta.statusCode != 200) {
      throw Exception('La función respondió HTTP ${respuesta.statusCode}.');
    }
    final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
    return datos['diferencia'] as int;
  }
}
