import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:proyecto1/MiApp.dart';

import 'firebase_options.dart';
import 'services/notificaciones_app.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  NotificacionesApp.instance.inicializar();

  runApp(Miapp());
}
