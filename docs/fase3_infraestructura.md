# Infraestructura y comprobación de la fase 3

Se utiliza Firebase Emulator Suite para Functions, Firestore y Auth. Permite ejecutar las funciones Python y revisar sus registros localmente. El emulador evita activar Blaze para esta práctica. FCM y Stripe siguen usando servicios externos reales en modo de prueba cuando corresponde.

La ruta `salud` comprueba que la función HTTP está viva. No certifica que Stripe, FCM o Firestore estén disponibles. Las pruebas de cada funcionalidad se documentan en sus apartados.

## Arranque

Desde la raíz del proyecto, con Firebase CLI, Python 3.11 y Java disponibles

```powershell
py -3.11 -m venv functions/venv
.\functions\venv\Scripts\python.exe -m pip install -r functions\requirements.txt
firebase emulators:start --config firebase.fase3.json --project demo-proyecto1 --only auth,firestore,functions
```

El proyecto `demo-proyecto1` sirve para las comprobaciones locales sin datos reales. Para conectar Flutter, usa el mismo ID que en su configuración Firebase y conecta Auth y Firestore a sus emuladores. Cambia también el ID en las URL de las funciones. Para las pruebas de Stripe y FCM, sigue sus documentos específicos y configura los secretos localmente.

## Ruta de salud y peticiones

Con los emuladores arrancados, abre otra terminal desde la raíz

```powershell
py -3.11 scripts/comprobar_servicio.py --project demo-proyecto1
```

La ruta de salud está en `http://127.0.0.1:5001/demo-proyecto1/us-central1/salud`. El script comprueba la respuesta y que las rutas privadas rechacen peticiones sin sesión. Termina con código distinto de cero si alguna comprobación falla. La opción `--stripe` comprueba además que el webhook rechaza una firma inválida y requiere el secreto local del webhook.

También puedes importar `docs/servicio_fase3.postman_collection.json` en Postman. Ajusta `baseUrl` si cambias el proyecto o el puerto.

## Evidencia de ejecución

En Emulator Suite UI, normalmente `http://127.0.0.1:4000`, abre Registros y filtra con

```text
metadata.emulator.name=functions
metadata.function.name=salud
```

Ejecuta la petición de salud y captura el registro de esa ejecución junto a la respuesta o la salida del script. Guarda la captura para el PDF final. Oculta tokens y secretos. Los archivos `*-debug.log` son temporales y pueden contener información sensible.
