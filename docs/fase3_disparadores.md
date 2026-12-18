# Disparador de Firestore y tarea programada

Al comparar poblaciones, la app envía su token de Firebase Authentication. La función HTTP lo verifica y guarda la comparación calculada en `comparaciones_paises`. El disparador `resumir_comparacion` crea un documento en `resumenes_comparaciones` con el mismo identificador. Si llega el mismo evento otra vez, se escribe sobre el mismo resumen.

La tarea `limpiar_comparaciones_diarias` está programada a las 03:00 UTC. Elimina comparaciones de más de siete días y sus resúmenes, hasta 200 pares por ejecución. Los registros restantes se procesan en ejecuciones posteriores.

## Prueba local

Arranca Auth, Firestore y Functions con el comando del README. En otra terminal, desde la raíz y con las dependencias Python instaladas, ejecuta

```powershell
.\functions\venv\Scripts\python.exe functions\probar_disparadores.py
```

El script crea una comparación de prueba, espera a que el disparador genere su resumen y elimina los documentos de prueba. Para ejecutar también la lógica de limpieza manualmente

```powershell
.\functions\venv\Scripts\python.exe functions\probar_disparadores.py --limpiar
```

Esta segunda opción borra también otras comparaciones de más de siete días del emulador `demo-proyecto1`. La prueba llama a la lógica de limpieza directamente. Para demostrar la programación en infraestructura desplegada, utiliza Cloud Scheduler.

## Prueba desde Flutter

La comparación requiere una sesión de Firebase Authentication. Para trabajar localmente, usa el mismo ID de proyecto en Flutter y en `firebase emulators:start`. Conecta Auth y Firestore a sus emuladores después de `Firebase.initializeApp` y antes de usarlos. En Chrome, las direcciones habituales son `127.0.0.1:9099` y `127.0.0.1:8080`. Inicia sesión en el emulador y configura `COMPARAR_PAISES_URL` con el mismo ID de proyecto.

Las colecciones de comparaciones y resúmenes están destinadas a escrituras del servidor mediante Admin SDK. Revisa las reglas de Firestore para impedir escrituras directas desde clientes antes de desplegar.
