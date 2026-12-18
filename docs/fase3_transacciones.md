# Transacciones de comparaciones

Cada comparación aceptada aumenta el contador del usuario en `estadisticas_comparaciones` y crea un documento en `comparaciones_paises`. La función Python lee el contador y escribe ambos documentos dentro de una transacción de Firestore. El identificador de operación permite repetir una petición sin incrementar dos veces el contador mientras se conserve su documento, normalmente durante siete días.

## Por qué se hace en el servidor

Dos peticiones pueden leer el mismo total antes de que ninguna escriba. Si ambas guardan el total más uno, se pierde un incremento. La transacción coordina las lecturas y escrituras y Firestore puede reintentarla si detecta conflictos. El servidor verifica la sesión y calcula el resultado. Un cliente modificado podría enviar un contador falso si se le permitiera decidirlo.

Firestore almacena documentos flexibles y ofrece transacciones entre documentos. Para este contador facilita trabajar con los datos que ya usa Firebase. Una base relacional ofrece tablas, restricciones y consultas con relaciones y uniones que resultan útiles cuando el modelo tiene muchas relaciones. Firestore exige planificar las consultas, los índices y la contención del contador. Un documento muy solicitado puede limitar el rendimiento. La transacción garantiza consistencia de las escrituras, aunque una petición puede fallar después de agotar los reintentos.

## Prueba concurrente local

Arranca Auth, Firestore y Functions con el proyecto `demo-proyecto1` según el README. En otra terminal ejecuta

```powershell
.\functions\venv\Scripts\python.exe functions\probar_concurrencia.py
```

El script lanza 50 peticiones HTTP simultáneas, comprueba el contador y repite una petición con el mismo identificador. Después ejecuta 50 incrementos sin transacción sobre un documento de prueba. Una barrera hace que todos lean el mismo valor antes de escribir para mostrar la pérdida de actualizaciones.

El resultado esperado es 50 con transacción, 50 después de repetir y 1 sin transacción. Los tiempos dependen del equipo. Si hay errores de contención o conexión, el script informa del fallo. Los documentos de comparación y el usuario anónimo de la prueba quedan en los emuladores; se pueden borrar reiniciando los emuladores sin importar datos previos.
