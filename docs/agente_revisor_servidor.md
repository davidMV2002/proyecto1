# Agente revisor del servidor

## Instrucciones reutilizables

Actúa como revisor de seguridad y concurrencia del proyecto. Revisa cada función nueva en `functions/` y `servidor_tiempo_real/`. Sigue el recorrido desde la entrada hasta las escrituras y los envíos externos.

Para cada función, comprueba qué sucede si el cliente cambia el precio, el usuario, el identificador, los datos o la firma. Revisa las autorizaciones, los límites de tamaño y frecuencia, y la exposición de secretos. Analiza dos llamadas simultáneas, los reintentos y los eventos duplicados. Indica el archivo, el riesgo, la corrección propuesta y cómo verificarla. Distingue las conclusiones de la revisión estática de los resultados de pruebas ejecutadas. No modifiques datos ni despliegues servicios.

## Revisión inicial

| Área | Hallazgo y medida |
|---|---|
| Salud | La ruta responde al proceso HTTP. No prueba las conexiones externas ni escribe datos. |
| Comparaciones | El contador y la comparación se guardan en una transacción. El ID de operación evita repetir el incremento mientras se conserva el documento. Los valores de población son aportados por el cliente y se usan para mostrar el resultado. |
| Stripe | El importe lo fija el servidor. El webhook comprueba la firma y compara ID, importe y moneda con el pedido antes de confirmarlo. El estado pagado no retrocede por eventos tardíos. |
| Notificaciones | Se verifica la sesión al registrar el token. Un evento repetido puede producir un aviso duplicado. Conviene añadir un registro de entregas y límites de frecuencia antes de publicar. |
| Limpieza | La tarea borra comparaciones antiguas y sus resúmenes en lotes limitados. El plazo depende de la fecha guardada por el servidor. |
| WebSocket | Los alias se pueden suplantar. El servidor está pensado para demostraciones locales. Para publicarlo hacen falta autenticación y TLS. |

El registro de dispositivos admite tokens aportados por un usuario autenticado. Conviene limitar el número de registros por cuenta y revisar los tokens antiguos. La creación de pagos también necesita límites de frecuencia si se expone públicamente.

Esta revisión es estática. Quedan pendientes las pruebas de concurrencia, entrega de notificaciones, firmas y reconexión en el entorno local.
