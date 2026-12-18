import 'package:flutter/material.dart';

import '../services/pais_api_service.dart';
import '../services/comparacion_paises_service.dart';
import '../widgets/comparacion_paises.dart';
import '../services/notificaciones_app.dart';

/// Consulta REST accesible desde la pantalla de Capitales.
class PaisesApiView extends StatefulWidget {
  const PaisesApiView({super.key});

  @override
  State<PaisesApiView> createState() => _PaisesApiViewState();
}

class _PaisesApiViewState extends State<PaisesApiView> {
  final _servicio = const PaisApiService();
  late Future<List<PaisApi>> _consulta;
  String _filtro = '';
  final List<PaisApi> _seleccionados = [];

  // Solo se permiten dos países con población disponible.
  void _alternarSeleccion(PaisApi pais) {
    setState(() {
      if (_seleccionados.contains(pais)) {
        _seleccionados.remove(pais);
      } else if (_seleccionados.length < 2 && pais.poblacion != null) {
        _seleccionados.add(pais);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _consulta = _servicio.obtenerPaises();
  }

  // Se crea un Future nuevo para que FutureBuilder repita la petición.
  void _recargar() {
    setState(() {
      _filtro = '';
      _seleccionados.clear();
      _consulta = _servicio.obtenerPaises();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Países y capitales · API'),
        actions: [
          IconButton(
            tooltip: 'Activar avisos',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () async {
              try {
                await NotificacionesApp.instance.activar();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudieron activar los avisos.')),
                  );
                }
              }
            },
          ),
          IconButton(
            onPressed: _recargar,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<PaisApi>>(
        future: _consulta,
        builder: (context, snapshot) {
          // Cada estado de la petición tiene su propio contenido.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return _MensajeApi(
              mensaje: error is PaisApiException
                  ? error.mensaje
                  : 'No se pudo cargar la lista.',
              onReintentar: _recargar,
            );
          }
          final paises = snapshot.data ?? const <PaisApi>[];
          if (paises.isEmpty) {
            return _MensajeApi(
              mensaje: 'La API no devolvió países.',
              onReintentar: _recargar,
            );
          }
          final visibles = paises.where((pais) {
            final texto = '${pais.nombre} ${pais.capital ?? ''}'.toLowerCase();
            return texto.contains(_filtro.trim().toLowerCase());
          }).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Buscar país o capital',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (valor) => setState(() => _filtro = valor),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selecciona dos países para comparar su población.'),
                  if (_seleccionados.length == 2)
                    ComparacionPaises(
                      key: ValueKey(_seleccionados.map((p) => p.nombre).join('|')),
                      paises: _seleccionados
                          .map((p) => PaisComparacion(p.nombre, p.poblacion!))
                          .toList(),
                    ),
                ],
              ),
            ),
              Expanded(
                child: visibles.isEmpty
                    ? const Center(child: Text('No hay coincidencias.'))
                    : ListView.builder(
                        itemCount: visibles.length,
                        itemBuilder: (context, index) {
                          final pais = visibles[index];
                        final seleccionado = _seleccionados.contains(pais);
                        return CheckboxListTile(
                          value: seleccionado,
                          onChanged: pais.poblacion == null ||
                                  (!seleccionado && _seleccionados.length >= 2)
                              ? null
                              : (_) => _alternarSeleccion(pais),
                            title: Text(pais.nombre),
                          subtitle: Text(
                            '${pais.capital ?? 'Capital no disponible'} · '
                            '${pais.poblacion == null ? 'Población no disponible' : '${pais.poblacion} habitantes'}',
                          ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MensajeApi extends StatelessWidget {
  const _MensajeApi({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensaje, textAlign: TextAlign.center),
            TextButton(onPressed: onReintentar, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
