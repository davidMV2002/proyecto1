# Evidencias de la actividad AI2

La pantalla de la actividad se abre desde **Capitales → Práctica AI2**. Usa la API pública de [CountriesNow](https://countriesnow.space/swagger-docs/), sin una clave. Las mediciones de esta guía se deben obtener al ejecutar la aplicación con conexión; todavía están pendientes y no se deben sustituir por cifras inventadas.

## Cómo registrar las evidencias

1. En **Red o cálculo**, pulsa **Medir respuesta grande**. Compara la duración de la petición HTTP con `jsonDecode` en la interfaz y en el isolate. El primer análisis JSON es síncrono y puede pausar momentáneamente el indicador; el segundo se ejecuta con `Isolate.run`. Anota también bytes, elementos y tiempo completo del isolate.
2. En **Pool de peticiones**, repite la ejecución con K = 1, 4, 8 y 16. Cada ejecución consulta 20 países y añade un recurso inválido a propósito. Comprueba en la traza los estados de cola, curso, terminada o fallida, y los tres intentos del recurso inválido.
3. En **Una petición compartida**, ejecuta 100 pares de consumidores concurrentes para el mismo país. Compara las llamadas físicas sin protección con las llamadas después de compartir el `Future` en curso. La demostración del código todavía invoca los dos consumidores desde el mismo servicio: el recuento ayuda a comprobar la sección crítica, pero falta provocar la carrera literal desde dos pantallas de la app.
4. En **El usuario va primero**, revisa los identificadores y marcas de tiempo. La demostración mantiene una cola de sincronización y sigue añadiendo solicitudes de usuario; después de tres de usuario atiende una de fondo. La garantía es ese límite de tres solicitudes prioritarias consecutivas. El tiempo máximo de espera depende además de las solicitudes de fondo que estén delante y de su duración.
5. Pulsa **Copiar evidencias para el informe** y pega el resultado en la sección de resultados de este archivo. Añade la curva de K y una explicación basada en las mediciones recogidas, además de una traza de prioridad.

## Resultados recogidos en el dispositivo

> Pendiente: sustituir esta nota tras ejecutar la aplicación. No se han medido tiempos reales durante la preparación del código.

### HTTP y decodificación JSON

| Medición | Resultado |
| --- | --- |
| Tiempo HTTP | Pendiente |
| `jsonDecode` en interfaz | Pendiente |
| `jsonDecode` en isolate | Pendiente |
| Tiempo completo del isolate | Pendiente |
| Tamaño y elementos de la respuesta | Pendiente |

### Pool

| K | Tiempo total | Terminadas | Fallidas |
| ---: | ---: | ---: | ---: |
| 1 | Pendiente | Pendiente | Pendiente |
| 4 | Pendiente | Pendiente | Pendiente |
| 8 | Pendiente | Pendiente | Pendiente |
| 16 | Pendiente | Pendiente | Pendiente |

Explicación de la curva observada: pendiente de las mediciones reales.

### Llamadas duplicadas

| Ejecuciones | Llamadas sin protección | Duplicadas antes | Llamadas compartidas | Duplicadas después |
| ---: | ---: | ---: | ---: | ---: |
| 100 | Pendiente | Pendiente | Pendiente | Pendiente |

Falta repetir y contar esta prueba provocando las solicitudes desde dos pantallas reales.

### Traza de prioridad

Pegar aquí la traza completa copiada desde la app, con identificadores, origen, prioridad, estado y marcas de tiempo: pendiente.

Peor caso de la regla: pendiente de redactar con la traza observada. Con el planificador actual, una tarea de fondo espera como máximo tres peticiones de usuario por cada hueco de servicio, además de las tareas de fondo que estuvieran antes en su cola.
