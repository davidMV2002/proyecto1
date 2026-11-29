# Bitácora de uso de IA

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

- 29/11/2026: se utilizó ChatGPT para adaptar a este proyecto la actividad del PDF `ActividadAI2_PSP_UT02_Tu_aplicaci_n_habla_con_la_red_sin_con.pdf`. Instrucción literal del usuario: «ahora hay q hacer este trabajo con lo q tenemos ya hecho en el proyecto». Se implementó una pantalla AI2 enlazada desde Capitales y un servicio con medición de red/JSON, decodificación en interfaz e isolate, pool K limitado con reintentos, mapa de futuros en curso para compartir peticiones y cola prioritaria con trazas. También se preparó la copia de evidencias y la guía `docs/ai2_trazas.md`. La API pública elegida fue CountriesNow, sin clave. Resultado: primera versión del código y documentación; no se verificó funcionalmente la app ni se obtuvieron cifras reales. `flutter analyze` no pudo completarse: la herramienta quedó sin salida y Dart informó `Acceso denegado` al iniciar el analysis server. Las medidas, pruebas de red, recuentos y trazas se deben recoger al ejecutar la app.

  - Instrucción literal de implementación de interfaz delegada a otro asistente de ChatGPT: «Implementa únicamente una nueva pantalla lib/views/AI2View.dart para la práctica AI2 de red/capitales. Sigue .codex/agents/ui-ux-pro-max.toml y .agents/skills/ui-ux-pro-max/SKILL.md, usa --stack flutter (busca recomendaciones con el script local), y no edites otros archivos ni hagas commits. La pantalla debe mostrar bloques visuales para medición HTTP/JSON/isolate con una animación visible, pool K=1/4/8/16 con estados por petición, deduplicación en 100 ejecuciones y cola de prioridad con trazas. Espera a integrar servicios: define un constructor que reciba un servicio Ai2CapitalesService, importándolo desde package:proyecto1/services/ai2_capitales_service.dart; asume esta API y tipos: servicio.medirRespuestaGrande() -> Future<MedicionRespuesta>; servicio.ejecutarPool({required int concurrencia, required void Function(EstadoPeticion) onEstado}) -> Future<ResultadoPool>; servicio.compararDeduplicacion({int ejecuciones=100}) -> Future<ResultadoDeduplicacion>; servicio.demostrarPrioridad({required void Function(RegistroPeticion) onRegistro}) -> Future<void>. Expón resultados, errores y estados con CTA clara; maneja mounted. No codifiques lógica de red en la vista. Como el archivo de servicio aún no existe, céntrate en la vista y deja types/import conforme al contrato exacto. Devuélveme resumen y validaciones, no commitees.» El asistente generó `AI2View.dart`; después se conectó a la implementación real, se añadió la ruta y se ajustó para registrar estados y copiar las evidencias. No se pudo validar visualmente en un dispositivo.

  - Aclaración pendiente para la defensa: la comparación de duplicados actual lanza dos consumidores concurrentes desde el servicio; el requisito pide provocar la carrera desde dos pantallas reales, por lo que esa evidencia aún debe completarse. No quedaron dudas de código sin resolver en esta primera iteración; la comprobación pendiente es ejecutarla y analizar sus resultados reales.
