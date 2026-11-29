import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:proyecto1/services/ai2_capitales_service.dart';

/// Pantalla de demostración de las cuatro partes de la actividad AI2.
class AI2View extends StatefulWidget {
  const AI2View({super.key, required this.servicio});

  final Ai2CapitalesService servicio;

  @override
  State<AI2View> createState() => _AI2ViewState();
}

class _AI2ViewState extends State<AI2View> {
  MedicionRespuesta? _medicion;
  ResultadoPool? _resultadoPool;
  ResultadoDeduplicacion? _deduplicacion;
  final List<EstadoPeticion> _estados = [];
  final List<RegistroPeticion> _traza = [];
  int _concurrencia = 4;
  bool _midiendo = false;
  bool _ejecutandoPool = false;
  bool _deduplicando = false;
  bool _priorizando = false;
  String? _error;

  bool get _ocupado =>
      _midiendo || _ejecutandoPool || _deduplicando || _priorizando;

  String get _resumenEvidencias {
    final salida = StringBuffer('Evidencias AI2 — capitales\n');
    final medicion = _medicion;
    if (medicion != null) {
      salida
        ..writeln('\nBloque 1 — HTTP y JSON')
        ..writeln('HTTP: ${medicion.duracionPeticion.inMicroseconds} us')
        ..writeln(
          'jsonDecode interfaz: ${medicion.duracionDecodificacionPrincipal.inMicroseconds} us',
        )
        ..writeln(
          'jsonDecode isolate: ${medicion.duracionDecodificacion.inMicroseconds} us',
        )
        ..writeln(
          'Isolate completo: ${medicion.duracionTotal.inMicroseconds} us',
        )
        ..writeln(
          'Respuesta: ${medicion.bytesRespuesta} bytes; ${medicion.cantidadItems} elementos',
        );
    }
    final pool = _resultadoPool;
    if (pool != null) {
      salida
        ..writeln('\nBloque 2 — Pool')
        ..writeln(
          'K=${pool.concurrencia}; total=${pool.duracionTotal.inMilliseconds} ms',
        )
        ..writeln('Terminadas=${pool.completadas}; fallidas=${pool.fallidas}')
        ..writeln('Estados:');
      for (final estado in _estados) {
        salida.writeln(
          '${estado.id} ${estado.recurso} ${estado.estado.name} intento=${estado.intento} ${estado.error ?? ''}',
        );
      }
    }
    final deduplicacion = _deduplicacion;
    if (deduplicacion != null) {
      salida
        ..writeln('\nBloque 3 — Deduplicación')
        ..writeln('Ejecuciones=${deduplicacion.ejecuciones}')
        ..writeln(
          'Llamadas antes=${deduplicacion.llamadasSinDeduplicar}; duplicadas=${deduplicacion.duplicadasAntes}',
        )
        ..writeln(
          'Llamadas después=${deduplicacion.llamadasDeduplicadas}; duplicadas=${deduplicacion.duplicadasDespues}',
        );
    }
    if (_traza.isNotEmpty) {
      salida.writeln('\nBloque 4 — Cola prioritaria');
      for (final registro in _traza) {
        salida.writeln(
          '${registro.creadoEn.toIso8601String()} ${registro.id} ${registro.origen} prioridad=${registro.prioridad} ${registro.estado} ${registro.mensaje}',
        );
      }
    }
    return salida.toString();
  }

  @override
  void dispose() {
    widget.servicio.cerrar();
    super.dispose();
  }

  Future<void> _medir() async {
    setState(() {
      _midiendo = true;
      _error = null;
      _medicion = null;
    });
    try {
      final resultado = await widget.servicio.medirRespuestaGrande();
      if (!mounted) return;
      setState(() => _medicion = resultado);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo medir la respuesta: $error');
    } finally {
      if (mounted) setState(() => _midiendo = false);
    }
  }

  Future<void> _ejecutarPool() async {
    setState(() {
      _ejecutandoPool = true;
      _error = null;
      _resultadoPool = null;
      _estados.clear();
    });
    try {
      final resultado = await widget.servicio.ejecutarPool(
        concurrencia: _concurrencia,
        onEstado: (estado) {
          if (!mounted) return;
          setState(() => _estados.add(estado));
        },
      );
      if (!mounted) return;
      setState(() => _resultadoPool = resultado);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo completar el pool: $error');
    } finally {
      if (mounted) setState(() => _ejecutandoPool = false);
    }
  }

  Future<void> _compararDeduplicacion() async {
    setState(() {
      _deduplicando = true;
      _error = null;
      _deduplicacion = null;
    });
    try {
      final resultado = await widget.servicio.compararDeduplicacion(
        ejecuciones: 100,
      );
      if (!mounted) return;
      setState(() => _deduplicacion = resultado);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo comparar la deduplicación: $error');
    } finally {
      if (mounted) setState(() => _deduplicando = false);
    }
  }

  Future<void> _demostrarPrioridad() async {
    setState(() {
      _priorizando = true;
      _error = null;
      _traza.clear();
    });
    try {
      await widget.servicio.demostrarPrioridad(
        onRegistro: (registro) {
          if (!mounted) return;
          setState(() => _traza.add(registro));
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo ejecutar la cola: $error');
    } finally {
      if (mounted) setState(() => _priorizando = false);
    }
  }

  String _duracion(Duration valor) {
    if (valor.inMicroseconds < 1000) return '${valor.inMicroseconds} µs';
    if (valor.inMilliseconds < 1000) return '${valor.inMilliseconds} ms';
    return '${(valor.inMilliseconds / 1000).toStringAsFixed(2)} s';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('AI2 · Red e isolates')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Text(
                  'La app trabaja mientras llegan los datos',
                  style: tema.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Práctica con capitales: petición HTTP, decodificación JSON, '
                  'peticiones concurrentes y prioridad para las solicitudes del usuario.',
                  style: tema.textTheme.bodyLarge,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _ErrorBanner(mensaje: _error!),
                ],
                const SizedBox(height: 20),
                _seccion(
                  context,
                  numero: '1',
                  titulo: 'Red o cálculo',
                  descripcion: 'Compara cuánto tarda la descarga, jsonDecode en el hilo de interfaz y jsonDecode en isolate.',
                  ocupado: _midiendo,
                  accion: 'Medir respuesta grande',
                  icono: Icons.speed,
                  onPressed: _ocupado ? null : _medir,
                  contenido: _medicion == null
                      ? null
                      : _DatosMedicion(
                          medicion: _medicion!,
                          formatoDuracion: _duracion,
                        ),
                ),
                _seccion(
                  context,
                  numero: '2',
                  titulo: 'Pool de peticiones',
                  descripcion: 'Ajusta K y observa cada petición en cola, en curso, terminada o fallida.',
                  ocupado: _ejecutandoPool,
                  accion: 'Ejecutar con K = $_concurrencia',
                  icono: Icons.hub_outlined,
                  onPressed: _ocupado ? null : _ejecutarPool,
                  selector: _SelectorConcurrencia(
                    valor: _concurrencia,
                    habilitado: !_ocupado,
                    onChanged: (valor) => setState(() => _concurrencia = valor),
                  ),
                  contenido: _resultadoPool == null && _estados.isEmpty
                      ? null
                      : _PanelPool(
                          resultado: _resultadoPool,
                          estados: _estados,
                          formatoDuracion: _duracion,
                        ),
                ),
                _seccion(
                  context,
                  numero: '3',
                  titulo: 'Una petición compartida',
                  descripcion: 'Lanza cien pares de solicitudes al mismo recurso y compara las llamadas duplicadas antes y después.',
                  ocupado: _deduplicando,
                  accion: 'Comparar 100 ejecuciones',
                  icono: Icons.content_copy,
                  onPressed: _ocupado ? null : _compararDeduplicacion,
                  contenido: _deduplicacion == null
                      ? null
                      : _DatosDeduplicacion(
                          resultado: _deduplicacion!,
                          formatoDuracion: _duracion,
                        ),
                ),
                _seccion(
                  context,
                  numero: '4',
                  titulo: 'El usuario va primero',
                  descripcion: 'Consulta la traza: las peticiones del usuario adelantan a la sincronización, que también acaba ejecutándose.',
                  ocupado: _priorizando,
                  accion: 'Ejecutar demostración',
                  icono: Icons.low_priority,
                  onPressed: _ocupado ? null : _demostrarPrioridad,
                  contenido: _traza.isEmpty
                      ? null
                      : _ListaTraza(registros: _traza),
                ),
                if (_medicion != null ||
                    _resultadoPool != null ||
                    _deduplicacion != null ||
                    _traza.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: _resumenEvidencias),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copiar evidencias para el informe'),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Consejo: repite el pool con K = 1, 4, 8 y 16 y anota el tiempo total de cada ejecución.',
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _seccion(
    BuildContext context, {
    required String numero,
    required String titulo,
    required String descripcion,
    required bool ocupado,
    required String accion,
    required IconData icono,
    required VoidCallback? onPressed,
    required Widget? contenido,
    Widget? selector,
  }) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colores.primaryContainer,
                  foregroundColor: colores.onPrimaryContainer,
                  child: Text(numero),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: tema.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(descripcion),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icono, color: colores.primary),
              ],
            ),
            if (selector != null) ...[const SizedBox(height: 12), selector],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onPressed,
              icon: ocupado
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(icono),
              label: Text(ocupado ? 'En ejecución…' : accion),
            ),
            if (ocupado) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              Text(
                'La animación sigue activa mientras se procesa la operación.',
                style: tema.textTheme.bodySmall,
              ),
            ],
            if (contenido != null) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              contenido,
            ],
          ],
        ),
      ),
    );
  }
}

class _SelectorConcurrencia extends StatelessWidget {
  const _SelectorConcurrencia({
    required this.valor,
    required this.habilitado,
    required this.onChanged,
  });

  final int valor;
  final bool habilitado;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final opcion in [1, 4, 8, 16])
        ChoiceChip(
          label: Text('K = $opcion'),
          selected: valor == opcion,
          onSelected: habilitado ? (_) => onChanged(opcion) : null,
        ),
    ],
  );
}

class _DatosMedicion extends StatelessWidget {
  const _DatosMedicion({required this.medicion, required this.formatoDuracion});

  final MedicionRespuesta medicion;
  final String Function(Duration) formatoDuracion;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _DatoFila(
        etiqueta: 'Petición HTTP',
        valor: formatoDuracion(medicion.duracionPeticion),
      ),
      _DatoFila(
        etiqueta: 'jsonDecode en interfaz',
        valor: formatoDuracion(medicion.duracionDecodificacionPrincipal),
      ),
      _DatoFila(
        etiqueta: 'jsonDecode en isolate',
        valor: formatoDuracion(medicion.duracionDecodificacion),
      ),
      _DatoFila(
        etiqueta: 'Tiempo completo',
        valor: formatoDuracion(medicion.duracionTotal),
      ),
      _DatoFila(
        etiqueta: 'Respuesta',
        valor:
            '${medicion.bytesRespuesta} bytes · ${medicion.cantidadItems} elementos',
      ),
      _DatoFila(
        etiqueta: 'Decodificación',
        valor: medicion.isolate ? 'Isolate.run' : 'Hilo de interfaz',
      ),
    ],
  );
}

class _PanelPool extends StatelessWidget {
  const _PanelPool({
    required this.resultado,
    required this.estados,
    required this.formatoDuracion,
  });

  final ResultadoPool? resultado;
  final List<EstadoPeticion> estados;
  final String Function(Duration) formatoDuracion;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (resultado case final valor?) ...[
        _DatoFila(etiqueta: 'Concurrencia', valor: 'K = ${valor.concurrencia}'),
        _DatoFila(
          etiqueta: 'Tiempo total',
          valor: formatoDuracion(valor.duracionTotal),
        ),
        _DatoFila(
          etiqueta: 'Terminadas / fallidas',
          valor: '${valor.completadas} / ${valor.fallidas}',
        ),
      ],
      const SizedBox(height: 8),
      for (final peticion in estados) _FilaPeticion(peticion: peticion),
    ],
  );
}

class _FilaPeticion extends StatelessWidget {
  const _FilaPeticion({required this.peticion});
  final EstadoPeticion peticion;

  @override
  Widget build(BuildContext context) {
    final (texto, color, icono) = switch (peticion.estado) {
      EstadoPeticionTipo.enCola => ('En cola', Colors.blueGrey, Icons.schedule),
      EstadoPeticionTipo.enCurso => ('En curso', Colors.blue, Icons.sync),
      EstadoPeticionTipo.terminada => (
        'Terminada',
        Colors.green,
        Icons.check_circle_outline,
      ),
      EstadoPeticionTipo.fallida => (
        'Fallida',
        Theme.of(context).colorScheme.error,
        Icons.error_outline,
      ),
    };
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icono, color: color, size: 20),
      title: Text(peticion.recurso),
      subtitle: Text(
        'Intento ${peticion.intento} · $texto${peticion.error == null ? '' : ' · ${peticion.error}'}',
      ),
      trailing: peticion.duracion == null
          ? null
          : Text('${peticion.duracion!.inMilliseconds} ms'),
    );
  }
}

class _DatosDeduplicacion extends StatelessWidget {
  const _DatosDeduplicacion({
    required this.resultado,
    required this.formatoDuracion,
  });
  final ResultadoDeduplicacion resultado;
  final String Function(Duration) formatoDuracion;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _DatoFila(
        etiqueta: 'Ejecuciones',
        valor: '${resultado.ejecuciones} pares',
      ),
      _DatoFila(
        etiqueta: 'Llamadas sin protección',
        valor: '${resultado.llamadasSinDeduplicar}',
      ),
      _DatoFila(
        etiqueta: 'Llamadas compartidas',
        valor: '${resultado.llamadasDeduplicadas}',
      ),
      _DatoFila(
        etiqueta: 'Duplicadas antes / después',
        valor: '${resultado.duplicadasAntes} / ${resultado.duplicadasDespues}',
      ),
      _DatoFila(
        etiqueta: 'Duración',
        valor: formatoDuracion(resultado.duracionTotal),
      ),
    ],
  );
}

class _ListaTraza extends StatelessWidget {
  const _ListaTraza({required this.registros});
  final List<RegistroPeticion> registros;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final registro in registros)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            registro.origen.toLowerCase().contains('usuario')
                ? Icons.person_outline
                : Icons.sync,
          ),
          title: Text('${registro.origen} · ${registro.estado}'),
          subtitle: Text(
            '${registro.id} · prioridad ${registro.prioridad} · '
            '${registro.creadoEn.toIso8601String()}\n'
            '${registro.mensaje}',
          ),
          isThreeLine: true,
        ),
    ],
  );
}

class _DatoFila extends StatelessWidget {
  const _DatoFila({required this.etiqueta, required this.valor});
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(etiqueta)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            valor,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.mensaje});
  final String mensaje;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(mensaje)),
          ],
        ),
      ),
    ),
  );
}
