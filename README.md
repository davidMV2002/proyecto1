# proyecto1

## Arquitectura y entrega de la fase 3

El diagrama de comunicación está en [arquitectura](docs/fase3_arquitectura.md). La configuración local, la revisión del servidor y los pasos para crear la etiqueta se explican en [versionado](docs/fase3_versionado.md).

## Infraestructura de la fase 3

Usamos Firebase Emulator Suite para las pruebas locales. El arranque, la ruta de salud, la colección de peticiones y la captura de registros se explican en `docs/fase3_infraestructura.md`.

## Avisos en tiempo real

El servidor Dart y el cliente Flutter comparten avisos mediante WebSocket. El arranque local y la prueba con dos clientes están descritos en `docs/fase3_tiempo_real.md`.

## Stripe en modo prueba

La entrada al evento cultural utiliza Stripe PaymentSheet en Android y Checkout en web. La configuración de secretos locales, Stripe CLI y emuladores está en `docs/fase3_stripe.md`.

## Transacciones de Firestore

Las comparaciones se registran junto al contador del usuario mediante una transacción. La prueba de 50 peticiones concurrentes y la comparación sin transacción se explican en `docs/fase3_transacciones.md`.

## Funciones como servicio en la fase 3

Una función como servicio (FaaS) ejecuta código cuando ocurre un evento. El proveedor administra las instancias y la infraestructura de ejecución. En este proyecto usamos Cloud Functions con Python y, para las pruebas locales, Firebase Emulator Suite.

La función `comparar_poblaciones` recibe una petición HTTPS de Flutter. La app actúa como cliente y la función como servidor, que verifica la sesión, calcula la diferencia y guarda la comparación. Cuando Firestore crea ese documento, `resumir_comparacion` recibe el evento y guarda un resumen. Firestore origina el evento y la función procesa los datos. Por último, Cloud Scheduler invoca `limpiar_comparaciones_diarias` a las 03:00 UTC para eliminar registros antiguos. La tarea se comunica con Firestore mediante el SDK de administración.

AWS Lambda también ejecuta funciones a partir de eventos y puede recibir peticiones mediante servicios como API Gateway. Supabase Edge Functions ofrece funciones HTTP en un entorno compatible con Deno, normalmente escritas en TypeScript. Ambos permiten ejecutar lógica sin administrar directamente los servidores. Elegimos Firebase por su integración con Auth y Firestore, que ya utiliza la aplicación.

Las instrucciones de prueba y los límites de la limpieza están en `docs/fase3_disparadores.md`.

## Fase 3: Firebase Functions en Python

La configuración local está en `firebase.fase3.json`. La función HTTP `salud` permite comprobar que el emulador de Functions responde.

Para probarlo desde PowerShell, abre la terminal en la raíz del proyecto. Necesitas Python 3.11, Firebase CLI y Java para el emulador de Firestore.

```powershell
py -3.11 -m venv functions/venv
.\functions\venv\Scripts\python.exe -m pip install -r functions\requirements.txt
firebase emulators:start --config firebase.fase3.json --project demo-proyecto1 --only auth,firestore,functions
```

Con los emuladores iniciados, abre `http://127.0.0.1:5001/demo-proyecto1/us-central1/salud` para comprobar la respuesta JSON. La interfaz de los emuladores está en `http://127.0.0.1:4000`.

El identificador `demo-proyecto1` se usa para pruebas locales. Si más adelante se conecta Flutter a estos emuladores, deberá usar el mismo identificador y la dirección accesible desde el dispositivo.

## Fase 3 · API REST de países

Desde **Capitales > Consultar países de la API** se carga una lista de países y
capitales mediante HTTPS. La búsqueda filtra los datos recibidos en la pantalla.

- `lib/services/pais_api_service.dart` contiene `PaisApi.fromJson`, el tiempo de espera de 8 segundos y un reintento para fallos temporales de la petición GET.
- `lib/views/paises_api_view.dart` muestra los estados de carga, error y lista vacía. Permite volver a consultar.
- La dirección se configura con `--dart-define`. La API pública elegida no requiere clave.

Para arrancar con la API pública, usa

```text
flutter run --dart-define=COUNTRIES_API_BASE_URL=https://countries.dev
```

En Android Studio, abre **Run > Edit Configurations** y añade
`--dart-define=COUNTRIES_API_BASE_URL=https://countries.dev` a los argumentos
adicionales de ejecución de Flutter. Reinicia la aplicación después de cambiar
el argumento. Sin configuración, la pantalla muestra cómo configurarla.

Aplicación Flutter con registro e inicio de sesión mediante Firebase Authentication y perfiles guardados en Cloud Firestore.

## Entrada a la app

`SplashView` comprueba la sesión y el perfil para decidir qué pantalla abrir:

- Sin sesión iniciada: `LoginView`.
- Con sesión, pero sin perfil: `CreatePerfilView`.
- Con perfil y bienvenida pendiente: `OnBoardingView`.
- Con perfil y bienvenida ya vista: `HomeView`.

Después de iniciar sesión se vuelve al splash para hacer estas comprobaciones. Al registrar una cuenta con correo y contraseña se abre la creación de perfil, donde se introduce el nombre y la edad. Tras guardar el perfil, comienza la bienvenida.

El acceso también ofrece Google en Android y en el navegador. Si el usuario aún no tiene perfil, se crea en `Perfiles/{uid}` con el nombre proporcionado por Google y la bienvenida pendiente; si ya existe, se conserva. La edad no se obtiene de Google. Si se cancela el acceso o se produce un error, la pantalla muestra un mensaje.

## Configuración del acceso con Google

1. En Firebase Authentication, activa el proveedor Google para el proyecto y configura el correo de asistencia solicitado.
2. Para Android, registra en los ajustes de la aplicación Firebase la huella SHA-1 del certificado con el que se firma la aplicación. Para obtener la huella de depuración, desde `android/` ejecuta `./gradlew signingReport` en Windows; usa la huella de la variante `debug`. Cada firma y equipo de desarrollo puede necesitar su propia huella.
3. Descarga de nuevo `google-services.json` desde los ajustes de la aplicación Android en Firebase después de registrar la huella y guárdalo en `android/app/`. Comprueba que pertenece al proyecto y al identificador de aplicación de este repositorio.
4. Para la web, verifica que el dominio desde el que se abre la app está autorizado en Firebase Authentication. Permite las ventanas emergentes si el navegador las bloquea.
5. Ejecuta `flutter pub get` y vuelve a compilar la aplicación. Comprueba en Android y navegador tanto el acceso como la cancelación y el error de conexión.

La configuración de Firebase identifica el proyecto; no incluyas contraseñas, claves privadas ni archivos de firma en el repositorio. La verificación real del acceso requiere tener configurados Firebase y la cuenta de prueba.

## Bienvenida y pantalla principal

La bienvenida tiene tres páginas deslizables y los botones **Siguiente**, **Omitir** y **Comenzar**. Al omitirla o completarla, se guarda `deslizablesVistos: true` en `Perfiles/{uid}` y se abre Home. Así no vuelve a mostrarse para ese perfil en los siguientes accesos. Si el campo no existe, la bienvenida se considera pendiente.

Home muestra un saludo con el nombre del perfil y un botón para cerrar sesión y volver al login. Su barra inferior incluye **Principal**, **Mapa**, **Capitales** y **Perfil**.

## Perfil y fotografía

La pestaña **Perfil** muestra el nombre y la edad del usuario que ha iniciado sesión. Permite modificar el nombre (obligatorio, de hasta 100 caracteres) y añadir o cambiar la fotografía desde la cámara o la galería. También permite borrar la foto tras pedir confirmación; se elimina el campo de la foto del perfil, no el documento completo. Se informa si falla la selección, el permiso o el guardado; cancelar la selección no cambia la foto anterior.

La fotografía se reduce y comprime como JPEG antes de codificarse en base64 y guardarse en el campo `fotoBase64` del documento `Perfiles/{uid}` en Firestore. Se guarda una miniatura de menos de 300 KiB en lugar del archivo original para mantener el documento por debajo del límite de tamaño de Firestore. Al mostrar la foto, la aplicación decodifica los datos guardados. La actualización solo modifica ese campo y conserva el resto del perfil.

En Android e iOS, la compresión se realiza mediante `compute` en un isolate mientras se muestra un indicador de espera. En web, `compute` se ejecuta en el hilo principal, por lo que una imagen grande podría afectar temporalmente a la interfaz. Esta opción guarda la foto en Firestore y no requiere configurar Firebase Storage ni activar Blaze.

En iOS se declaran los motivos para utilizar la cámara y la fototeca. Android usa los selectores del sistema proporcionados por `image_picker`; en navegador, la disponibilidad de la cámara depende del dispositivo y del navegador. Las pruebas reales de permisos, cámara y galería deben hacerse en cada plataforma.

## Mapa y ubicación

La pestaña **Mapa** muestra OpenStreetMap, la ubicación del propio usuario y marcadores de capitales cargados desde Firestore. Al tocar un marcador se muestra el nombre de la capital, su país y la distancia en línea recta desde la última posición obtenida del usuario. Si no se dispone de la ubicación, se informa al usuario y se ofrece obtenerla. Al abrirla, la app solicita permiso para obtener una posición puntual y centrar el mapa. Cuando se obtiene la posición, se intenta guardar en el perfil propio de Firestore como `ubicacion` (`GeoPoint`) y `fechaUbicacion` (`Timestamp` del servidor). Las reglas actuales solo permiten al propietario leer o modificar su perfil; no se consultan ni muestran ubicaciones de otros perfiles. Si el guardado falla, se informa y el mapa sigue funcionando con la posición obtenida en el dispositivo. Si la ubicación no está disponible, el mapa conserva un centro predeterminado y permite reintentar.

En Android se declaran permisos de ubicación aproximada y precisa, y en iOS la descripción del uso de ubicación en primer plano. En navegador se necesita un contexto seguro (HTTPS o localhost) y conceder el permiso del navegador. El mapa necesita conexión para descargar las teselas; si los servicios de ubicación están apagados, se deniega el permiso o se agota el tiempo de espera, se informa al usuario y se puede reintentar.

### Capitales en Firestore

La colección `Capitales` contiene un documento por capital, con estos campos:

| Campo | Tipo Firestore | Ejemplo |
| --- | --- | --- |
| `nombre` | `string` | `Madrid` |
| `pais` | `string` | `España` |
| `ubicacion` | `GeoPoint` | latitud `40.4168`, longitud `-3.7038` |
| `zona` | `string` | `Sur` |
| `poblacion` | `number` (entero) | población de referencia de la ciudad |
| `anioPoblacion` | `number` (entero) | año de la cifra de población |
| `fuentePoblacion` | `string` | enlace a la fuente de la cifra |
| `fechaAnadida` | `Timestamp` | fecha de creación del documento |

Se han cargado 20 capitales europeas como datos de ejemplo. La colección y sus documentos se pueden ampliar con esa misma estructura; los documentos sin los campos correctos se omiten. Las reglas de `firestore.rules`, ya desplegadas en este proyecto, permiten a usuarios autenticados leer `Capitales` y reservan la lectura y escritura de cada perfil a su propietario. La aplicación no puede modificar las capitales con estas reglas; su administración se realiza desde Firebase. La aplicación muestra un aviso y permite reintentar si no puede cargar las capitales. La ubicación propia se obtiene en el dispositivo y se guarda con su fecha en el perfil privado del usuario; no se muestra a otros usuarios.

### Consultas de capitales

La pestaña **Capitales** ofrece cuatro consultas a Firestore:

1. **Zona y población:** combina `where` de igualdad para la zona y una población mínima.
2. **Más pobladas:** ordena por población descendente y limita el resultado a diez.
3. **Por fechas:** filtra `fechaAnadida` por un intervalo que incluye ambos días elegidos en la zona horaria del dispositivo. Es la fecha de incorporación de la capital a la aplicación, no una fecha histórica de la ciudad.
4. **Todas:** ordena alfabéticamente, carga diez documentos por página y utiliza `startAfterDocument` para continuar desde el último resultado.

Cada consulta se ejecuta con `get()` al seleccionarla o actualizar sus filtros: se necesita una instantánea puntual, no una escucha continua. La vista del mapa usa `snapshots()` por separado para actualizar los marcadores mientras está abierta. El índice compuesto de zona y población se declara en `firestore.indexes.json`; para desplegarlo en el proyecto configurado se usa `firebase deploy --only firestore:indexes`. Si el índice se acaba de crear, Firestore puede necesitar tiempo para terminar de construirlo.

Las consultas por población y fecha requieren que los documentos tengan los campos correspondientes; Firestore no incluye los documentos que carecen del campo por el que se filtra u ordena.

Las zonas siguen la clasificación geográfica [M49 de la ONU](https://unstats.un.org/unsd/methodology/m49/). Las poblaciones proceden de Wikidata (propiedad P1082) y su año y enlace individual constan en `datos/capitales_consultas.json`. Son datos educativos de años distintos y de entidades con límites administrativos distintos, por lo que las cifras no constituyen una serie estadística homogénea. `fechaAnadida` conserva la fecha de creación real de cada documento; las 20 capitales iniciales se crearon el mismo día.

### Práctica AI2: red e isolates

Desde la pestaña **Capitales**, el botón **Práctica AI2** abre una pantalla de demostración en cuatro bloques. Las consultas de capitales usan la API pública [countries.dev](https://countries.dev/docs), sin clave. La medición de JSON grande descarga el archivo de países [mledoze/countries](https://github.com/mledoze/countries/blob/master/countries.json) desde GitHub Raw; incluye capitales y otros campos, y el repositorio informa un tamaño de 1,33 MB:

1. Mide la petición HTTP y compara `jsonDecode` en el hilo de interfaz y en `Isolate.run`. La descarga es asíncrona con `await`; el indicador animado permanece visible mientras se procesa la respuesta.
2. Ejecuta hasta 20 consultas de capitales con un pool limitado a K = 1, 4, 8 o 16. Cada consulta muestra sus cambios de estado y reintenta los fallos con espera creciente. La demostración añade un recurso inválido para poder ver el estado fallido.
3. Compara cien pares de solicitudes simultáneas antes y después de compartir el `Future` en curso con un mapa. La prueba cuenta llamadas HTTP físicas.
4. Registra solicitudes de usuario y de sincronización de fondo. Después de tres solicitudes de usuario consecutivas, atiende una de fondo; genera nuevas solicitudes de usuario mientras la sincronización continúa.

La pantalla permite copiar los resultados y las trazas para guardarlos en el repositorio. Las mediciones y las trazas reales están pendientes de obtener en el dispositivo; no se han rellenado valores de ejemplo como si fueran resultados. La prueba de deduplicación actual crea dos consumidores concurrentes desde el servicio y sirve para comparar llamadas; aún hay que repetir la evidencia solicitada desde dos pantallas reales de la aplicación. Consulta [la guía de evidencias AI2](docs/ai2_trazas.md).

### Capitales cerca de mí

La lista **Capitales cerca de mí** muestra las capitales ordenadas por distancia en línea recta desde la última ubicación obtenida en el dispositivo. Cada resultado indica la distancia y permite abrir el detalle de la capital. Si no se dispone de ubicación, es necesario conceder permiso y volver a intentarlo. La posición usada para ordenar también se guarda, junto con su fecha, en el perfil privado del usuario; no se muestra a otros usuarios.

La aplicación escucha la colección `Capitales` con `snapshots()`: así puede actualizar el mapa y la lista si los documentos cambian mientras están abiertos. La distancia se calcula y la lista se ordena en el dispositivo, a partir de esas capitales y de la posición local; Firestore no realiza una consulta ordenada por distancia. Por tanto, esta lista no sustituye las cuatro consultas específicas requeridas por la práctica.

En Android e iOS, el cálculo y la ordenación se ejecutan en un isolate que comunica el progreso a la interfaz. Para unas veinte capitales no es imprescindible usar un isolate; se utiliza para practicar y comprobar la comunicación sin bloquear la pantalla. En web no está disponible `Isolate.spawn`, por lo que el cálculo se realiza en el hilo principal cediendo el control entre lotes y la ordenación también se hace en ese hilo. La ubicación y la lectura de Firestore son operaciones asíncronas y permanecen fuera del isolate.

### Organización del código del mapa

- `lib/views/mapa_view.dart` coordina la pantalla, muestra el mapa y la ubicación propia, y gestiona los controles y mensajes.
- `lib/services/gps_admin.dart` comprueba el servicio y los permisos de ubicación, obtiene una posición puntual y calcula la distancia hasta una capital mediante `Geolocator.distanceBetween`, en metros o kilómetros.
- `lib/services/capitales_service.dart` lee las capitales de Firestore y convierte los documentos válidos para mostrarlos en el mapa.

La pantalla usa Firebase para leer las capitales y guardar en el perfil privado la posición propia y su fecha. No consulta terremotos ni ubicaciones de perfiles de otras personas.

### Tecnologías de localización

El GPS usa señales de satélites: ofrece buena precisión en exteriores, aunque puede tardar en obtener una posición, consumir más batería y funcionar peor en interiores. La localización por red utiliza antenas móviles o redes Wi-Fi: suele responder rápido y funcionar mejor en interiores, pero depende de la cobertura y normalmente es menos precisa. El proveedor combinado del dispositivo utiliza las fuentes disponibles, junto con otros sensores cuando corresponde, para equilibrar precisión, tiempo de respuesta y consumo. La precisión real depende del entorno, el dispositivo y el permiso concedido; conviene usar la precisión necesaria para la tarea y evitar lecturas continuas cuando basta una posición puntual, como en este mapa.

## Pendiente de completar

- Añadir las fotos de bienvenida; por ahora se muestran iconos en su lugar.


## Fase 3 · Funciones como valores

En `lib/views/CapitalesView.dart`, el resumen de los resultados cargados usa funciones de Dart sobre los documentos de Firestore.

- `SeleccionarCapital` define con `typedef` el tipo del callback. El padre lo pasa a `_CapitalSeleccionable` mediante `onSeleccionar`.
- `resumenCapitales` usa `map` para extraer nombres, `where` para descartar nombres vacíos, `sort` para ordenarlos y `fold` para sumar la población disponible.
- `crearContadorSeleccion` devuelve un cierre que conserva el contador de selecciones mientras la pantalla está abierta.
- Para verlo, abre Capitales, espera los resultados y pulsa una capital. El detalle se abre y el contador de detalles abiertos aumenta al volver al listado.
