# Notificaciones push

Cuando se crea el resumen de una comparación, la función intenta enviar un aviso FCM a los dispositivos registrados por su solicitante. El token se guarda en `Perfiles/{uid}/tokens_fcm/{hash}` mediante una función autenticada. El contenido del aviso incluye la ruta `comparacion` y el identificador de la comparación.

## Integración Flutter

El botón de campana de la pantalla de países solicita permiso. `NotificacionesApp` conecta los mensajes con la pantalla del resumen y restaura el registro cuando ya existe permiso. El navegador principal debe usar `NotificacionesApp.instance.navigatorKey`. Antes de cerrar sesión se debe llamar a `NotificacionesApp.instance.retirarDispositivo()` mientras la sesión siga activa.

Configura `FCM_REGISTRO_URL` con la URL de `registrar_dispositivo` al ejecutar Flutter. El archivo `web/firebase-messaging-sw.js` incluye la configuración pública de Firebase para recibir mensajes web en segundo plano.

Por ejemplo, cuando la función esté desplegada en el proyecto configurado, añade a `flutter run` el argumento `--dart-define=FCM_REGISTRO_URL=https://us-central1-proyecto1-98a31.cloudfunctions.net/registrar_dispositivo`. Para el emulador usa su URL y el mismo proyecto en Auth, Firestore y Functions. La URL del emulador debe ser accesible desde el dispositivo.

La clave VAPID pública se puede sustituir mediante `FCM_VAPID_KEY`. No se deben guardar claves privadas ni credenciales de servicio en el repositorio.

## Entorno

FCM requiere conexión al servicio real y credenciales autorizadas en el servidor. El proyecto de demostración `demo-proyecto1` omite el envío. Para probar push se necesita un proyecto Firebase real, con Auth, Firestore y el servidor configurados para ese proyecto. El emulador no sustituye FCM.

Las reglas de Firestore deben impedir que clientes ajenos lean o escriban tokens. El servidor usa Admin SDK para administrarlos. La entrega de eventos puede repetirse, por lo que un aviso podría recibirse más de una vez.
