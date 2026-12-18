import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Solicita un pago al servidor. El precio se decide en la función Python.
class PagosStripeService {
  static const _url = String.fromEnvironment('STRIPE_CREAR_URL');

  static String nuevaOperacion() {
    final azar = Random.secure();
    return List.generate(16, (_) => azar.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Future<Map<String, dynamic>> crearPago(String operacion, {required bool web}) async {
    if (_url.isEmpty) throw StateError('Falta configurar STRIPE_CREAR_URL.');
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) throw StateError('Inicia sesión para pagar.');
    final respuesta = await http.post(
      Uri.parse(_url),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({'operacion_id': operacion, 'plataforma': web ? 'web' : 'movil'}),
    ).timeout(const Duration(seconds: 45));
    if (respuesta.statusCode != 200) {
      throw StateError('No se pudo crear el pago (HTTP ${respuesta.statusCode}).');
    }
    return jsonDecode(respuesta.body) as Map<String, dynamic>;
  }
}
