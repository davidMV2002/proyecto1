import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../views/resumen_comparacion_view.dart';
import 'notificaciones_service.dart';

/// Conecta los mensajes FCM con el navegador de la aplicación.
class NotificacionesApp {
  NotificacionesApp._();
  static final instance = NotificacionesApp._();
  final navigatorKey = GlobalKey<NavigatorState>();
  final _servicio = NotificacionesService();
  StreamSubscription<User?>? _sesion;
  String? _pendiente;
  Timer? _reintento;
  bool _listo = false;

  void inicializar() {
    if (_sesion != null) return;
    if (kIsWeb && Uri.base.queryParameters['notificacion'] == 'comparacion') {
      _pendiente = Uri.base.queryParameters['id'];
    }
    _sesion = FirebaseAuth.instance.authStateChanges().listen((usuario) async {
      if (usuario == null) {
        _listo = false;
        _reintento?.cancel();
        await _servicio.detener(retirarToken: false);
        return;
      }
      try {
        await _iniciar(solicitarPermiso: false);
        _abrirPendiente();
      } catch (error) {
        _mostrarError(error);
      }
    });
  }

  Future<void> activar() => _iniciar(solicitarPermiso: true);

  Future<void> _iniciar({required bool solicitarPermiso}) => _servicio.iniciar(
        solicitarPermiso: solicitarPermiso,
        alRecibir: (mensaje) {
          final contexto = navigatorKey.currentContext;
          if (contexto != null) {
            ScaffoldMessenger.of(contexto).showSnackBar(SnackBar(
              content: Text(mensaje.notification?.body ?? 'Tienes un aviso nuevo.'),
              action: SnackBarAction(label: 'Abrir', onPressed: () => _abrir(mensaje)),
            ));
          }
        },
        alAbrir: _abrir,
        alError: _mostrarError,
      );

  void _abrir(RemoteMessage mensaje) {
    if (mensaje.data['ruta'] == 'comparacion') {
      _pendiente = mensaje.data['comparacion_id'] as String?;
      _abrirPendiente();
    }
  }

  void _abrirPendiente() {
    if (!_listo || _pendiente == null || FirebaseAuth.instance.currentUser == null) return;
    final navegador = navigatorKey.currentState;
    if (navegador == null) {
      _reintento?.cancel();
      _reintento = Timer(const Duration(milliseconds: 300), _abrirPendiente);
      return;
    }
    final id = _pendiente!;
    _pendiente = null;
    if (id.isEmpty || id.contains('/')) return;
    navegador.push(MaterialPageRoute(builder: (_) => ResumenComparacionView(id: id)));
  }

  /// Splash llama aquí después de resolver el destino inicial.
  void listoParaNavegar() {
    _listo = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrirPendiente());
  }

  void _mostrarError(Object error) {
    final contexto = navigatorKey.currentContext;
    if (contexto != null) {
      ScaffoldMessenger.of(contexto).showSnackBar(
        const SnackBar(content: Text('No se pudieron configurar los avisos.')),
      );
    }
  }

  /// Ejecutar antes de FirebaseAuth.signOut para retirar el token.
  Future<void> retirarDispositivo() => _servicio.detener();
}
