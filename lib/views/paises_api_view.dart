import 'package:flutter/material.dart';

import '../services/pais_api_service.dart';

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

  @override
  void initState() {
    super.initState();
    _consulta = _servicio.obtenerPaises();
  }

  // Se crea un Future nuevo para que FutureBuilder repita la petición.
  void _recargar() {
    setState(() {
      _filtro = '';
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
              Expanded(
                child: visibles.isEmpty
                    ? const Center(child: Text('No hay coincidencias.'))
                    : ListView.builder(
                        itemCount: visibles.length,
                        itemBuilder: (context, index) {
                          final pais = visibles[index];
                          return ListTile(
                            title: Text(pais.nombre),
                            subtitle: Text(pais.capital ?? 'Capital no disponible'),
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
