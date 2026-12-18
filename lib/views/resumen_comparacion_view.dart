import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Muestra el resultado concreto al abrir una notificación.
class ResumenComparacionView extends StatelessWidget {
  final String id;

  const ResumenComparacionView({super.key, required this.id});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Resumen de comparación')),
        body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance.collection('comparaciones_paises').doc(id).get(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return const Center(child: Text('No se pudo cargar el resumen.'));
            final datos = snapshot.data?.data();
            if (datos == null) return const Center(child: Text('El resumen ya no está disponible.'));
            final paises = datos['paises'];
            final nombres = paises is List
                ? paises.whereType<Map>().map((p) => p['nombre']).join(', ')
                : '';
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text('$nombres\nDiferencia de población: ${datos['diferencia']} habitantes.'),
            );
          },
        ),
      );
}
