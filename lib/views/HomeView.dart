import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:proyecto1/DataHolder.dart';
import 'package:proyecto1/insLib/BotBarStyle.dart';
import 'package:proyecto1/services/notificaciones_app.dart';
import 'package:proyecto1/views/pago_stripe_view.dart';
import 'package:proyecto1/views/avisos_tiempo_real_view.dart';

class Homeview extends StatefulWidget {
  const Homeview({super.key});

  @override
  State<Homeview> createState() => _HomeviewState();
}

class _HomeviewState extends State<Homeview> {
  FirebaseFirestore db=FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    Dataholder.instance.iBarIndex=0;

  }

  Future<void> cerrarSesion() async {
    try {
      await NotificacionesApp.instance.retirarDispositivo();
    } catch (_) {
      // El cierre de sesión continúa aunque no se pueda contactar con el servidor.
    }
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/LoginView', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: .center,
        children: [
          Text("Hola " + Dataholder.instance.perfilUsuario.nombre.toString()),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AvisosTiempoRealView()),
            ),
            child: const Text('Avisos en tiempo real'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PagoStripeView()),
            ),
            child: const Text('Entrada al evento cultural'),
          ),
          TextButton(onPressed: cerrarSesion, child: Text("Cerrar sesión")),
        ],
      ),
      bottomNavigationBar: Botbarstyle(
        iBarIndex: Dataholder.instance.iBarIndex,
      ),
    );
  }
}
