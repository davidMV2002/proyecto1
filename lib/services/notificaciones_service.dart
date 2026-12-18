import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Gestiona permisos, tokens y aperturas de notificaciones tras iniciar sesión.
class NotificacionesService {
  static const _registroUrl = String.fromEnvironment('FCM_REGISTRO_URL');
  static const _vapid = String.fromEnvironment(
    'FCM_VAPID_KEY',
    defaultValue: 'BAOmb50uaEdekcKrA4YWszqXJlIPeRxwWV0JfmVgHfSE7OP9vt-0z8aT2aOC6oa7RqPcWnPe6bOJCqaQcng7pHI',
  );

  final List<StreamSubscription<dynamic>> _suscripciones = [];
  String? _token;

  Future<void> _enviarToken(String token, String accion) async {
    if (_registroUrl.isEmpty) throw StateError('Falta FCM_REGISTRO_URL.');
    final id = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (id == null) throw StateError('Inicia sesión antes de registrar avisos.');
    final respuesta = await http.post(
      Uri.parse(_registroUrl),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $id'},
      body: jsonEncode({'token': token, 'accion': accion}),
    ).timeout(const Duration(seconds: 15));
    if (respuesta.statusCode != 200) {
      throw StateError('El registro de avisos respondió HTTP ${respuesta.statusCode}.');
    }
  }

  /// Llamar desde una acción del usuario, después de iniciar sesión.
  Future<void> iniciar({
    required void Function(RemoteMessage) alRecibir,
    required void Function(RemoteMessage) alAbrir,
    required void Function(Object) alError,
    bool solicitarPermiso = true,
  }) async {
    if (_suscripciones.isNotEmpty) return;
    final mensajeria = FirebaseMessaging.instance;
    final permiso = solicitarPermiso
        ? await mensajeria.requestPermission()
        : await mensajeria.getNotificationSettings();
    if (permiso.authorizationStatus != AuthorizationStatus.authorized &&
        permiso.authorizationStatus != AuthorizationStatus.provisional) return;
    final token = await mensajeria.getToken(vapidKey: kIsWeb ? _vapid : null);
    if (token == null) throw StateError('No se pudo obtener el token FCM.');
    await _enviarToken(token, 'registrar');
    _token = token;
    _suscripciones.add(FirebaseMessaging.onMessage.listen(alRecibir, onError: alError));
    _suscripciones.add(FirebaseMessaging.onMessageOpenedApp.listen(alAbrir, onError: alError));
    _suscripciones.add(mensajeria.onTokenRefresh.listen((nuevo) async {
      try {
        final anterior = _token;
        await _enviarToken(nuevo, 'registrar');
        _token = nuevo;
        if (anterior != null && anterior != nuevo) await _enviarToken(anterior, 'eliminar');
      } catch (error) {
        alError(error);
      }
    }, onError: alError));
    final inicial = await mensajeria.getInitialMessage();
    if (inicial != null) alAbrir(inicial);
  }

  /// Llamar antes de cerrar la sesión para retirar el dispositivo.
  Future<void> detener({bool retirarToken = true}) async {
    for (final suscripcion in _suscripciones) {
      await suscripcion.cancel();
    }
    _suscripciones.clear();
    final token = _token;
    _token = null;
    if (retirarToken && token != null) {
      try {
        await _enviarToken(token, 'eliminar');
      } finally {
        // Invalida el token local aunque falle la petición de retirada.
        await FirebaseMessaging.instance.deleteToken();
      }
    }
  }
}
