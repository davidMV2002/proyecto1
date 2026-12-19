# Arquitectura de la fase 3

```mermaid
flowchart TD
    app["Aplicación Flutter"]
    api["API pública de países"]
    http["Cloud Functions HTTP"]
    db["Firestore"]
    evento["Función de Firestore"]
    fcm["Firebase Cloud Messaging"]
    ws["Servidor Dart WebSocket"]
    otro["Segundo cliente"]

    app <-->|"1 · Petición y respuesta HTTPS"| api
    app <-->|"1 · Petición y respuesta HTTPS"| http
    http -->|"Guarda comparación"| db
    db -->|"4 · Documento creado"| evento
    evento -->|"Solicita aviso"| fcm
    fcm -->|"2 · Notificación push"| app
    app <-->|"3 · Canal WebSocket"| ws
    otro <-->|"3 · Canal WebSocket"| ws
```

| Modelo | Cuándo conviene |
|---|---|
| 1. Petición y respuesta | Consultar países o solicitar una operación concreta al servidor. |
| 2. Push | Avisar al usuario aunque no esté usando la pantalla de la aplicación. |
| 3. WebSocket | Intercambiar avisos entre clientes conectados sin consultar repetidamente. |
| 4. Disparador | Procesar un documento cuando Firestore detecta su creación. |

La función programada limpia comparaciones antiguas. Stripe confirma los pedidos mediante un webhook firmado. En las pruebas locales, Functions y Firestore se ejecutan en los emuladores.
