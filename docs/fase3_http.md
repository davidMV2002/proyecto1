# Comparación de poblaciones por HTTP

La función `comparar_poblaciones` recibe por POST entre 2 y 10 países con nombre y población. Devuelve los países ordenados y la diferencia entre la mayor y la menor población. Los datos se usan para mostrar una comparación, sin modificar Firestore ni conceder permisos.

## Prueba local

Arranca los emuladores siguiendo el README. En PowerShell se puede probar la función con

```powershell
$cuerpo = @{
  operacion_id = [guid]::NewGuid().ToString('N')
  paises = @(@{nombre='España'; poblacion=48000000}, @{nombre='Portugal'; poblacion=10000000})
} | ConvertTo-Json -Depth 4
$sesion = Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key' -ContentType 'application/json' -Body '{"returnSecureToken":true}'
Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:5001/demo-proyecto1/us-central1/comparar_poblaciones' -Headers @{Authorization = "Bearer $($sesion.idToken)"} -ContentType 'application/json' -Body ([System.Text.Encoding]::UTF8.GetBytes($cuerpo))
```

El resultado esperado para estos datos de ejemplo es `diferencia = 38000000`. Las pruebas del cálculo se pueden lanzar desde la raíz con `python -m unittest discover -s functions`.

La petición necesita un token del emulador de Auth y un identificador de operación. La función guarda la comparación y activa el disparador descrito en `docs/fase3_disparadores.md`.

## Cliente Flutter

`ComparacionPaisesService` llama a la función con la URL recibida mediante `--dart-define`. Para probar en Chrome con el emulador local

```powershell
flutter run -d chrome --dart-define=COMPARAR_PAISES_URL=http://127.0.0.1:5001/demo-proyecto1/us-central1/comparar_poblaciones
```

La pantalla de países permite seleccionar dos países con población disponible. El widget `ComparacionPaises` recibe los datos seleccionados y muestra el resultado, la carga o el error. La API pública debe incluir el campo `population` para habilitar la selección.

Al ejecutar Flutter, conserva también el `--dart-define=COUNTRIES_API_BASE_URL` que utilizas para la API pública. El comando anterior muestra únicamente la configuración de la función local.

En un móvil físico, `127.0.0.1` apunta al propio móvil. Para pruebas en red local hay que usar la dirección del ordenador y permitir la conexión al emulador. En Android Emulator se utiliza normalmente `10.0.2.2`.

## Límites

La función es pública y solo realiza un cálculo sobre datos recibidos. No se debe reutilizar esta autorización abierta para operaciones privadas o que cambien datos. Para producción conviene limitar los orígenes web y añadir los controles de acceso y uso necesarios.
