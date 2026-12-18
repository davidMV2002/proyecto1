import 'package:flutter/material.dart';

import '../services/comparacion_paises_service.dart';

/// Botón reutilizable para comparar los países mostrados en la app.
class ComparacionPaises extends StatefulWidget {
  final List<PaisComparacion> paises;

  const ComparacionPaises({super.key, required this.paises});

  @override
  State<ComparacionPaises> createState() => _ComparacionPaisesState();
}

class _ComparacionPaisesState extends State<ComparacionPaises> {
  bool _cargando = false;
  String? _mensaje;

  Future<void> _comparar() async {
    setState(() {
      _cargando = true;
      _mensaje = null;
    });
    try {
      final diferencia = await ComparacionPaisesService().comparar(widget.paises);
      if (!mounted) return;
      setState(() => _mensaje = 'Diferencia de población: $diferencia habitantes.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _mensaje = 'No se pudo comparar: $error');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElevatedButton(
            onPressed: _cargando || widget.paises.length < 2 || widget.paises.length > 10
                ? null
                : _comparar,
            child: Text(_cargando ? 'Comparando…' : 'Comparar poblaciones'),
          ),
          if (_mensaje != null) Text(_mensaje!),
        ],
      );
}
