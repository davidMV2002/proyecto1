import 'package:flutter/material.dart';
import 'package:proyecto1/services/notificaciones_app.dart';
import 'package:proyecto1/services/ai2_capitales_service.dart';
import 'package:proyecto1/views/CreatePerfilView.dart';
import 'package:proyecto1/views/AI2View.dart';
import 'package:proyecto1/views/CapitalesView.dart';
import 'package:proyecto1/views/HomeView.dart';
import 'package:proyecto1/views/LoginView.dart';
import 'package:proyecto1/views/PerfilView.dart';
import 'package:proyecto1/views/mapa_view.dart';
import 'package:proyecto1/views/OnBoardingView.dart';
import 'package:proyecto1/views/RegistroView.dart';
import 'package:proyecto1/views/SplashView.dart';

class Miapp extends StatelessWidget {
  const Miapp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotificacionesApp.instance.navigatorKey,
      title: 'PRIMER PROYECTO',
      routes: {
        '/SplashView': (context) => const SplashView(),
        '/OnBoardingView': (context) => const Onboardingview(),
        '/LoginView': (context) => Loginview(),
        '/RegistroView': (context) => Registroview(),
        '/CreatePerfilView': (context) => Createperfilview(),
        '/HomeView': (context) => Homeview(),
        '/MapaView': (context) => const MapaView(),
        '/CapitalesView': (context) => const CapitalesView(),
        '/AI2View': (context) => AI2View(servicio: Ai2CapitalesService()),
        '/PerfilView': (context) => const PerfilView(),
        // Sustituye estos avisos por tus pantallas cuando las implementes.
        '/XXX': (context) => const _PantallaPendiente('XXX'),
      },
      initialRoute: '/SplashView',
    );
  }
}

class _PantallaPendiente extends StatelessWidget {
  const _PantallaPendiente(this.nombre);
  final String nombre;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(nombre)),
    body: Center(child: Text('Pantalla $nombre pendiente de implementar.')),
  );
}
