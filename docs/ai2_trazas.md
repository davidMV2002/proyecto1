# Evidencias de la actividad AI2

La pantalla se abre desde **Capitales → Práctica AI2**. Las consultas usan [countries.dev](https://countries.dev/docs), sin clave: `/countries?fields=name,capital` carga la lista y `/name/{país}?fields=name,capital` consulta un país. La medición de JSON grande descarga [mledoze/countries](https://github.com/mledoze/countries/blob/master/countries.json) desde GitHub Raw.

## Resultados recogidos en el dispositivo

### Bloque 1 — HTTP y JSON

| Medición | Resultado |
| --- | ---: |
| Petición HTTP | 713 832 µs (713,832 ms) |
| `jsonDecode` en interfaz | 59 617 µs (59,617 ms) |
| `jsonDecode` en isolate | 82 892 µs (82,892 ms) |
| Tiempo completo de `Isolate.run` | 160 207 µs (160,207 ms) |
| Respuesta | 1 398 218 bytes; 250 elementos |

La espera de red se hace con `await`: tarda unos 714 ms, pero al ser asíncrona no necesita ocupar un isolate. El `jsonDecode` en el hilo de interfaz tarda unos 60 ms, suficiente para retrasar varios fotogramas; por eso se compara con `Isolate.run`. En este dispositivo, el isolate tarda más en decodificar (unos 83 ms, más 160 ms de operación completa), pero permite mantener libre el hilo de interfaz. La medición registra que hay que valorar la fluidez además del tiempo total. La animación está implementada en la pantalla; falta adjuntar una captura o anotación visual al informe.

### Bloque 2 — Pool

| K | Tiempo total | Terminadas | Fallidas |
| ---: | ---: | ---: | ---: |
| 1 | 3 674 ms | 20 | 1 |
| 4 | 2 034 ms | 20 | 1 |
| 8 | 1 932 ms | 20 | 1 |
| 16 | 1 444 ms | 20 | 1 |

En las cuatro ejecuciones terminaron las 20 consultas válidas y falló el recurso inválido tras tres intentos, con HTTP 404. Los tiempos observados bajan de 3 674 ms con K = 1 a 2 034 ms con K = 4, 1 932 ms con K = 8 y 1 444 ms con K = 16. K = 8 solo mejora 102 ms respecto a K = 4; K = 16 es el más rápido en estas pruebas. El patrón sugiere que concurrir reduce la espera secuencial, aunque la mejora entre K = 4 y K = 8 es pequeña. Como hay una sola medición por valor y la red varía, conviene presentarlo como tendencia observada, no como curva estable.

Extracto de la traza del recurso inválido:

```text
pool-21 __recurso_inexistente_ai2__ enCurso intento=1
pool-21 __recurso_inexistente_ai2__ enCola intento=1 HTTP 404
pool-21 __recurso_inexistente_ai2__ enCurso intento=2
pool-21 __recurso_inexistente_ai2__ enCola intento=2 HTTP 404
pool-21 __recurso_inexistente_ai2__ enCurso intento=3
pool-21 __recurso_inexistente_ai2__ fallida intento=3 HTTP 404
```

### Bloque 3 — Peticiones compartidas

| Ejecuciones | Llamadas sin protección | Duplicadas antes | Llamadas compartidas | Duplicadas después |
| ---: | ---: | ---: | ---: | ---: |
| 100 pares | 200 | 100 | 100 | 0 |

El mapa de `Future` en curso evita una segunda llamada durante la misma petición compartida. **Esta medida se obtuvo desde dos consumidores concurrentes del servicio, no desde dos pantallas reales.** El enunciado pide que esa carrera se provoque desde dos pantallas; esta parte sigue pendiente y no debe presentarse como evidencia completa del criterio.

### Bloque 4 — Prioridad y ausencia de inanición

La traza recogida contiene 30 peticiones de usuario y las 6 peticiones de sincronización de fondo; todas acabaron. Se atienden como máximo tres solicitudes de usuario seguidas antes de una de fondo. Ejemplo del primer ciclo:

| Hora | Identificador | Origen | Estado |
| --- | --- | --- | --- |
| 13:59:04.672139 | usuario-91 | Usuario | En curso |
| 13:59:04.827299 | usuario-91 | Usuario | Terminada |
| 13:59:04.827365 | usuario-92 | Usuario | En curso |
| 13:59:04.912817 | usuario-93 | Usuario | En curso |
| 13:59:05.022917 | fondo-85 | Sincronización | En curso |
| 13:59:05.291319 | fondo-85 | Sincronización | Terminada |

Finalización de las tareas de fondo:

| Identificador | Estado final | Hora |
| --- | --- | --- |
| fondo-85 | Terminada | 13:59:05.291319 |
| fondo-86 | Terminada | 13:59:05.646400 |
| fondo-87 | Terminada | 13:59:06.110695 |
| fondo-88 | Terminada | 13:59:06.532369 |
| fondo-89 | Terminada | 13:59:06.866085 |
| fondo-90 | Terminada | 13:59:07.167671 |

La regla evita que la sincronización se quede esperando indefinidamente: al completar tres tareas de usuario, el planificador reserva el siguiente turno a una tarea de fondo. El peor caso de espera incluye la petición que ya estuviera en curso, hasta tres peticiones de usuario antes de cada tarea de fondo anterior y la duración de las propias tareas de fondo que estén delante.

## Pendiente antes de entregar

- Medir el pool con K = 1, 4 y 8, completar la tabla y explicar la curva con los cuatro resultados.
- Hacer personalmente la prueba de cien ejecuciones desde dos pantallas reales, antes y después de compartir la petición; conservar ambos recuentos.
- Probar que la animación sigue mientras llega y se decodifica el JSON, y documentar el cierre de la pantalla durante el trabajo del isolate.
- Preparar el informe PDF de hasta tres páginas con enlace a la rama y estos resultados; añadir la curva del pool y la explicación del peor caso.
- En la defensa, predecir cómo cambia la traza al modificar K o la regla de prioridad y comprobarlo en la app.
