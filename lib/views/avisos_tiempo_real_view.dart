import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/tiempo_real_service.dart';

/// Sala compartida de avisos con estado de conexión visible.
class AvisosTiempoRealView extends StatefulWidget {
  const AvisosTiempoRealView({super.key});

  @override
  State<AvisosTiempoRealView> createState() => _AvisosTiempoRealViewState();
}

class _AvisosTiempoRealViewState extends State<AvisosTiempoRealView> {
  final _servicio = TiempoRealService();
  final _texto = TextEditingController();
  final _alias = TextEditingController(
    text: FirebaseAuth.instance.currentUser?.displayName ?? 'Usuario',
  );
  final _mensajes = <Map<String, dynamic>>[];
  late final StreamSubscription<Map<String, dynamic>> _eventos;
  String _estado = 'desconectado';
  int _conectados = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _eventos = _servicio.eventos.listen((evento) {
      if (!mounted) return;
      setState(() {
        switch (evento['tipo']) {
          case 'estado':
            _estado = evento['estado'] as String;
            if (_estado == 'conectado') _error = null;
          case 'historial':
            _mensajes
              ..clear()
              ..addAll((evento['mensajes'] as List).whereType<Map<String, dynamic>>());
            _conectados = evento['conectados'] as int;
          case 'mensaje':
            _mensajes.add(evento);
            if (_mensajes.length > 50) _mensajes.removeAt(0);
          case 'presencia':
            _conectados = evento['conectados'] as int;
          case 'error':
            _error = evento['mensaje'] as String;
        }
      });
    });
  }

  void _enviar() {
    if (_servicio.enviar(_texto.text)) {
      _texto.clear();
    } else {
      setState(() => _error = 'Conéctate y escribe un aviso de hasta 300 caracteres.');
    }
  }

  @override
  void dispose() {
    unawaited(_eventos.cancel());
    unawaited(_servicio.dispose());
    _texto.dispose();
    _alias.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Avisos en tiempo real')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _alias,
                  maxLength: 24,
                  enabled: _estado == 'desconectado',
                  decoration: const InputDecoration(labelText: 'Alias de la sala'),
                ),
                Row(children: [
                  Expanded(child: Text('Estado: $_estado · Conectados: $_conectados')),
                  TextButton(
                    onPressed: () async {
                      if (_estado == 'desconectado') {
                        _servicio.conectar(_alias.text);
                      } else {
                        await _servicio.desconectar();
                        if (mounted) setState(() => _conectados = 0);
                      }
                    },
                    child: Text(_estado == 'desconectado' ? 'Conectar' : 'Desconectar'),
                  ),
                ]),
                if (_error != null) Text(_error!),
                Expanded(
                  child: ListView.builder(
                    itemCount: _mensajes.length,
                    itemBuilder: (_, i) => ListTile(
                      title: Text(_mensajes[i]['alias']?.toString() ?? ''),
                      subtitle: Text(_mensajes[i]['texto']?.toString() ?? ''),
                    ),
                  ),
                ),
                TextField(
                  controller: _texto,
                  maxLength: 300,
                  onSubmitted: (_) => _enviar(),
                  decoration: InputDecoration(
                    labelText: 'Escribe un aviso',
                    suffixIcon: IconButton(
                      onPressed: _estado == 'conectado' ? _enviar : null,
                      icon: const Icon(Icons.send),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
