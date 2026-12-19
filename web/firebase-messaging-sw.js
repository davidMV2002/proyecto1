// Gestiona la apertura antes de que Firebase registre su manejador de clics.
self.addEventListener('notificationclick', (event) => {
  const datos = event.notification?.data?.FCM_MSG?.data;
  if (datos?.ruta !== 'comparacion' || !/^[a-f0-9]{64}$/.test(datos.comparacion_id || '')) return;
  event.stopImmediatePropagation();
  event.notification.close();
  const destino = new URL('/', self.location.origin);
  destino.searchParams.set('notificacion', 'comparacion');
  destino.searchParams.set('id', datos.comparacion_id);
  event.waitUntil((async () => {
    const ventanas = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    const ventana = ventanas.find((cliente) => new URL(cliente.url).origin === destino.origin);
    if (ventana) {
      const abierta = await ventana.navigate(destino.href);
      if (abierta) return abierta.focus();
    }
    return self.clients.openWindow(destino.href);
  })());
});

// Firebase Messaging para mensajes recibidos en segundo plano en la web.
importScripts('https://www.gstatic.com/firebasejs/12.19.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/12.19.0/firebase-messaging-compat.js');

// Este archivo local se genera desde firebase_options.dart antes de compilar.
importScripts('firebase-messaging-config.js');
firebase.initializeApp(self.FIREBASE_CONFIG);

// Los mensajes con notificación se muestran automáticamente por FCM.
firebase.messaging();
