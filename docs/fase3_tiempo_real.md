# Avisos en tiempo real

El servidor Dart usa Shelf y `shelf_web_socket` para mantener varias conexiones abiertas. Cada aviso se envía a todos los clientes conectados. Al entrar o reconectar se recuperan los últimos 50 avisos, guardados en memoria.

El servidor atiende las conexiones de forma asíncrona y usa isolates de Dart para decodificar mensajes sin bloquear la sala. El orden se conserva dentro de cada conexión.

Flutter usa `web_socket_channel`. Si se pierde la conexión, intenta reconectar con esperas crecientes hasta 30 segundos. Los avisos que se intenten enviar sin conexión no se guardan en una cola. Al reiniciar el servidor se pierde el historial.

## Arranque local

Desde la raíz del proyecto, abre una terminal y ejecuta

```powershell
Set-Location servidor_tiempo_real
dart pub get
dart run bin/servidor.dart
```

En otra terminal, desde esa misma carpeta, puedes conectar un segundo cliente

```powershell
dart run bin/cliente.dart Ana
```

Abre Flutter y entra en **Avisos en tiempo real** desde Inicio. En Chrome o escritorio local se usa `ws://127.0.0.1:8088/ws` por defecto. En Android Emulator usa `--dart-define=WS_URL=ws://10.0.2.2:8088/ws`.

Para un móvil físico, inicia el servidor en una red local de confianza con

```powershell
$env:HOST = '0.0.0.0'
dart run bin/servidor.dart
```

Configura `WS_URL` con la IP del ordenador y el puerto 8088. El cortafuegos debe permitir la conexión en esa red. La ruta `/salud` devuelve el estado del servidor.

## Evidencias para después

Conecta dos clientes con alias distintos y envía un aviso desde cada uno. Detén el servidor, observa el estado de reconexión y vuelve a arrancarlo. Comprueba que ambos clientes vuelven a recibir avisos.

Los alias son de demostración y no verifican la identidad. El servidor escucha en local por defecto. Para publicarlo habría que añadir autenticación, autorización, límites de conexión y TLS (`wss://`).
