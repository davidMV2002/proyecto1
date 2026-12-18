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

// Configuración pública de la aplicación web de FlutterFire.
firebase.initializeApp({
  apiKey: 'AIzaSyCYkFhpvXlyAh0V5rYxGO7XMti6EdfxQhM',
  appId: '1:113466658501:web:7c8bf53e18758c7318aaac',
  messagingSenderId: '113466658501',
  projectId: 'proyecto1-98a31',
  authDomain: 'proyecto1-98a31.firebaseapp.com',
  storageBucket: 'proyecto1-98a31.firebasestorage.app',
});

// Los mensajes con notificación se muestran automáticamente por FCM.
firebase.messaging();
