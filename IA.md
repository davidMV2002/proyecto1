# Bitácora de uso de IA

## Fase 3: arquitectura y versionado

- Herramienta: ChatGPT/Codex.
- Se preparó el diagrama de petición-respuesta, push, WebSocket y disparadores.
- Se creó la definición del agente revisor en `agents/revisor_servidor.toml` y se documentó una revisión estática en `docs/agente_revisor_servidor.md`.
- Se detectaron posibles avisos duplicados y suplantación de alias en el servidor local. Se añadió un límite de tramas antes de decodificarlas con isolates.
- Se retiraron las claves públicas predeterminadas de Stripe y VAPID del código. La configuración web se genera localmente.
- Quedan pendientes las pruebas, las evidencias y la etiqueta final.

## Fase 3: infraestructura y comprobaciones

- Herramienta: ChatGPT/Codex.
- Se prepararon un script y una colección Postman para comprobar la salud y el rechazo de peticiones sin sesión.
- Se documentó el uso de los emuladores y la captura de registros.
- Queda pendiente ejecutar las comprobaciones y guardar la evidencia real.

## Fase 3: avisos mediante WebSocket

- Herramienta: ChatGPT/Codex.
- Se preparó un servidor Dart con Shelf y un cliente Flutter para compartir avisos.
- El cliente intenta reconectar con esperas crecientes y recupera el historial disponible.
- Los alias son de demostración. Las comprobaciones con dos clientes quedan pendientes.

## Fase 3: Stripe en modo prueba

- Herramienta: ChatGPT/Codex.
- Se prepararon la creación autenticada del pago, el webhook firmado y la consulta del pedido en Flutter.
- Se eligió una entrada cultural ficticia de 5,00 €. El servidor fija el precio y admite únicamente claves de prueba.
- Se añadió la configuración pública facilitada para PaymentSheet. Los secretos se configuran localmente y quedan fuera de Git.
- Pendientes la adaptación nativa de Android y las comprobaciones posteriores.
- Se adaptaron `MainActivity`, el manifiesto y los temas claro y oscuro para PaymentSheet y el retorno de Stripe. Las pruebas siguen pendientes.

## Fase 3: preparación de notificaciones push

- Herramienta: ChatGPT/Codex.
- Se prepararon el registro autenticado de dispositivos, el envío dirigido al solicitante y un servicio Flutter para permisos y mensajes.
- Se incorporó la clave VAPID pública facilitada para web.
- Queda pendiente integrar el servicio en el inicio de sesión y la navegación, configurar el service worker web y revisar las reglas de Firestore.
- Se adaptó el registro a `Perfiles`, se añadieron el service worker, las reglas de acceso y la pantalla del resumen. Se preparó el coordinador de navegación y el botón para solicitar permiso. Falta conectar la clave del navegador y la retirada del dispositivo al cerrar sesión.
- Se conectó el navegador de `MiApp`, se esperó la redirección de Splash y se añadió la retirada del dispositivo al cerrar sesión en Home. Las pruebas quedan pendientes.

## Fase 3: transacciones y concurrencia

- Herramienta: ChatGPT/Codex.
- Petición: «Vamos con el siguiente».
- Se preparó una transacción que guarda la comparación y aumenta el contador del usuario. El identificador de operación evita duplicados durante el periodo de conservación.
- Se añadió un script local para lanzar 50 peticiones y contrastar el contador con incrementos sin transacción.
- La ejecución y sus resultados quedan pendientes de comprobar en el emulador.

## Fase 3: eventos y limpieza programada

- Herramienta: ChatGPT/Codex.
- Petición: «genial vamos con el siguiente punto».
- Se vinculó la comparación HTTP con Firebase Authentication y Firestore.
- Se preparó un disparador que genera resúmenes con un identificador estable y una tarea diaria que elimina registros antiguos en lotes.
- Se añadió un script local para comprobar el disparador y ejecutar opcionalmente la lógica de limpieza.
- Queda pendiente ejecutar las pruebas en el entorno local.

## Fase 3: función HTTP de comparación

- Herramienta: ChatGPT/Codex.
- Petición: «Vamos con el siguiente».
- Se prepararon una función HTTP, un cliente Flutter, un widget reutilizable y pruebas del cálculo.
- La función valida los datos y limita el número de países. El cálculo no escribe en Firestore.
- Queda pendiente conectar el widget a la pantalla existente y verificarlo con los emuladores.
- Se conectó el widget a la pantalla de países mediante la selección de dos países. Se amplió el modelo para leer `population` cuando está disponible. Queda pendiente probar la integración en el entorno local.

## Fase 3: configuración de Firebase Functions

- Herramienta: ChatGPT/Codex.
- Petición: «Vamos con el siguiente punto».
- Se preparó una configuración local para Functions en Python y los emuladores de Auth y Firestore.
- Se añadió la función HTTP `salud` para comprobar la respuesta del emulador de Functions.
- Se documentaron los comandos de instalación y arranque. La configuración de esta fase se guarda en un archivo separado para conservar la configuración anterior.
- Queda pendiente comprobar el arranque en el entorno local.

## Fase 3 · API REST

- Herramienta: ChatGPT/Codex. Instrucción literal «Muy bien vamos con el siguiente punto». Aclaración literal «no necesitas tomar el control de mi pc para poder modificar los archivos».
- Resultado: se añadió el cliente HTTPS de países con modelo `fromJson`, timeout y reintento, y una pantalla con carga, error y lista vacía. Se documentó la configuración en el README.
- Ajustes: se reutilizó la API pública de países del proyecto y se configuró la dirección mediante `--dart-define`. La terminal del entorno no pudo iniciarse por el error del sandbox, por lo que queda pendiente comprobar la ejecución de la app.
- Aclaración técnica: se reintenta una vez la consulta GET ante fallos temporales. Los errores de configuración y formato se muestran sin repetir la petición.

- 11/11/2026: se utilizó un asistente de IA para ayudar a implementar y documentar el acceso con Google en Android y navegador, junto con la creación o recuperación del perfil en Firestore. La integración debe probarse con la configuración real de Firebase antes de darla por verificada.

- 11/11/2026: se utilizó un asistente de IA para implementar y documentar el mapa con OpenStreetMap, la ubicación voluntaria de perfiles y el cálculo de distancias con comunicación de progreso. La verificación en dispositivos y con las reglas reales de Firestore sigue siendo necesaria.

- 11/11/2026: se utilizó un asistente de IA para comparar la organización del mapa con el ejemplo del profesor y separar las responsabilidades de ubicación y Firestore, conservando la confirmación antes de compartir la ubicación.

- 11/11/2026: se utilizó un asistente de IA para adaptar el mapa a la ubicación propia, eliminando de la pantalla la consulta y publicación de ubicaciones de perfiles.

- 11/11/2026: se utilizó un asistente de IA para añadir marcadores de capitales cargados desde Firestore, documentar la estructura de la colección y cargar 20 capitales de ejemplo. La lectura depende de las reglas de Firestore.

- 11/11/2026: se utilizó un asistente de IA para preparar la pantalla de perfil y el tratamiento de la fotografía, tomando como referencia el ejemplo del profesor y la alternativa de miniatura en Firestore descrita en la actividad. La selección, los permisos y el guardado requieren pruebas reales.

- 11/11/2026: se utilizó un asistente de IA para adaptar la fotografía del perfil a una miniatura comprimida en Firestore, según la alternativa elegida. La selección y el guardado necesitan pruebas reales en los dispositivos previstos.

- 11/11/2026: se utilizó un asistente de IA para añadir la edición del nombre y el borrado confirmado de la foto del perfil, y para calcular la distancia desde la ubicación propia a la capital seleccionada. Estas acciones no borran el documento del perfil ni implementan una lista de capitales cercanas.

- 11/11/2026: se utilizó un asistente de IA para añadir la lista de capitales ordenadas por distancia y documentar el cálculo y su progreso. La ubicación permanece en el dispositivo.

- 11/11/2026: se utilizó un asistente de IA para corregir la espera indefinida de la lista de capitales cercanas cuando el mapa ya había recibido los datos, y preparar una prueba de regresión.

- 11/11/2026: se utilizó un asistente de IA para guardar la ubicación y su fecha en el perfil privado, conservando el funcionamiento del mapa si falla la escritura.

- 11/11/2026: se utilizó un asistente de IA para preparar la pantalla de consultas de capitales, su índice de Firestore y la documentación de los datos y criterios de lectura.

- 29/11/2026: se utilizó ChatGPT para adaptar a este proyecto la actividad del PDF `ActividadAI2_PSP_UT02_Tu_aplicaci_n_habla_con_la_red_sin_con.pdf`. Instrucción literal inicial del usuario: «ahora hay q hacer este trabajo con lo q tenemos ya hecho en el proyecto». Se implementó una pantalla AI2 enlazada desde Capitales y un servicio con medición de red/JSON, decodificación en interfaz e isolate, pool K limitado con reintentos, mapa de futuros en curso y cola prioritaria con trazas. La primera versión usó CountriesNow; la ruta de respuesta grande falló con timeout y se sustituyó por el JSON público de `mledoze/countries`, que el usuario probó correctamente. Tras fallos en las otras rutas de CountriesNow, el pool, la comparación y la prioridad se cambiaron a countries.dev, cuyas rutas de lista y país se verificaron en el navegador.

- 29/11/2026: se utilizó ChatGPT para incorporar y valorar las evidencias reales. Instrucciones literales del usuario: «pool peticiones tampoco me va, me sale lo del tiempo, creo q tampoco ira la api, busca una solucion o algo q lo sustituya, y ya q estas revisalo para las peticiones compartidas y el usuario va primero»; «perdona q no te lo dije, la medicion de la respuesta grande ya va, bien ahora si continua con lo q te dije arriba»; y «Estas son las evidencias. Haz con ellas lo q tengas q hacer y dime los commits y cuantos puntos llevo de practica». Se leyó el registro adjunto y el enunciado de la práctica. Se anotaron en `docs/ai2_trazas.md` los tiempos HTTP/JSON, la medición de K=16, los recuentos 200/100 y 100/0, un extracto de la traza de prioridad y las tareas pendientes. Resultado: se confirmaron 20 peticiones válidas y una fallida tras tres intentos, seis tareas de fondo terminadas y 30 solicitudes de usuario. La prueba de duplicados sigue sin ser desde dos pantallas reales, tal como exige el enunciado; no se presenta como completada. No se pudo terminar `dart analyze` por `CreateFile failed 5 (Acceso denegado)` al iniciar el servidor de análisis; sí se aplicó el formateo Dart y `git diff --check` pasó.

- 29/11/2026: el usuario aportó una nueva evidencia del bloque 2: ejecución del pool con K=1, 3 674 ms, 20 peticiones terminadas y una fallida tras tres intentos HTTP 404. Se actualizó `docs/ai2_trazas.md`; quedan por registrar K=4 y K=8 para completar la curva.

- 29/11/2026: el usuario aportó el resultado del pool con K=4: 2 034 ms, 20 terminadas y 1 fallida. Se actualizó la tabla y se describió la tendencia observada como provisional, porque aún falta K=8 y solo hay una medición por valor.

- 29/11/2026: el usuario aportó el resultado del pool con K=8: 1 932 ms, 20 terminadas y 1 fallida. Se completó la tabla K=1/4/8/16 y se anotó que K=8 mejora 102 ms frente a K=4; la tendencia sigue siendo orientativa porque solo se midió una vez cada concurrencia.

  - Instrucción literal de implementación de interfaz delegada a otro asistente de ChatGPT: «Implementa únicamente una nueva pantalla lib/views/AI2View.dart para la práctica AI2 de red/capitales. Sigue .codex/agents/ui-ux-pro-max.toml y .agents/skills/ui-ux-pro-max/SKILL.md, usa --stack flutter (busca recomendaciones con el script local), y no edites otros archivos ni hagas commits. La pantalla debe mostrar bloques visuales para medición HTTP/JSON/isolate con una animación visible, pool K=1/4/8/16 con estados por petición, deduplicación en 100 ejecuciones y cola de prioridad con trazas. Espera a integrar servicios: define un constructor que reciba un servicio Ai2CapitalesService, importándolo desde package:proyecto1/services/ai2_capitales_service.dart; asume esta API y tipos: servicio.medirRespuestaGrande() -> Future<MedicionRespuesta>; servicio.ejecutarPool({required int concurrencia, required void Function(EstadoPeticion) onEstado}) -> Future<ResultadoPool>; servicio.compararDeduplicacion({int ejecuciones=100}) -> Future<ResultadoDeduplicacion>; servicio.demostrarPrioridad({required void Function(RegistroPeticion) onRegistro}) -> Future<void>. Expón resultados, errores y estados con CTA clara; maneja mounted. No codifiques lógica de red en la vista. Como el archivo de servicio aún no existe, céntrate en la vista y deja types/import conforme al contrato exacto. Devuélveme resumen y validaciones, no commitees.» El asistente generó `AI2View.dart`; después se conectó a la implementación real, se añadió la ruta y se ajustó para registrar estados y copiar las evidencias. No se pudo validar visualmente en un dispositivo.

  - Aclaración pendiente para la defensa: la comparación de duplicados actual lanza dos consumidores concurrentes desde el servicio; el requisito pide provocar la carrera desde dos pantallas reales, por lo que esa evidencia aún debe completarse. No quedaron dudas de código sin resolver en esta primera iteración; la comprobación pendiente es ejecutarla y analizar sus resultados reales.


## Fase 3 — Funciones como valores

- Herramienta: ChatGPT/Codex. Instrucción literal: «genial ya hice la rama. Vamos ahora con el paso 2, cuando lo tengas pasame un commit para hacerle a la rama x fa, y comenta lo q añadas gracias».
- Resultado: se añadió el resumen de capitales con map, where, sort y fold, un cierre para contar selecciones y un callback tipado para las tarjetas. Se documentaron las ubicaciones en README.md.
- Ajustes: se integraron las funciones con los resultados existentes de Firestore. Hubo un conflicto del editor entre el contenido en memoria y en disco, por lo que se recargó el archivo y se comprobó la integración en el editor.
- Aclaración técnica: el cierre conserva su contador en la función devuelta y el callback permite al hijo comunicar la selección al padre. Queda pendiente comprobar la ejecución en la aplicación.
