# Entrada al evento cultural con Stripe

La entrada ficticia cuesta 5,00 € y se cobra únicamente en modo prueba. El servidor fija el importe. En Android se utiliza PaymentSheet y en web se abre Stripe Checkout.

`crear_pago` verifica la sesión de Firebase y crea un PaymentIntent o una sesión de Checkout. El identificador de operación evita crear dos pagos al repetir la misma petición. `webhook_stripe` verifica la firma y actualiza el pedido mediante una transacción. La pantalla consulta el estado de Firestore y espera la confirmación del servidor.

## Configuración local para las pruebas

Usa una cuenta de Stripe en modo prueba. Desde la raíz del proyecto, instala las dependencias con `flutter pub get` y el Python del entorno virtual con `python -m pip install -r functions/requirements.txt`.

En Windows puedes usar `.\functions\venv\Scripts\python.exe -m pip install -r functions\requirements.txt`. Tras los cambios nativos de Android, detén la app y vuelve a compilarla.

Para recibir los eventos en el emulador, inicia Stripe CLI en otra terminal. Sustituye el ID si usas otro proyecto Firebase.

```powershell
stripe listen --events payment_intent.succeeded,payment_intent.payment_failed,checkout.session.completed,checkout.session.async_payment_succeeded --forward-to http://127.0.0.1:5001/proyecto1-98a31/us-central1/webhook_stripe
```

Crea localmente `functions/.secret.local` con la clave secreta de prueba `STRIPE_SECRET_KEY` y el secreto de firma `STRIPE_WEBHOOK_SECRET` que muestra el CLI. No compartas estos valores ni subas el archivo a Git. Reinicia los emuladores después de cambiarlo.

Arranca Auth, Firestore y Functions con el ID del proyecto que usa Flutter. En Flutter configura `STRIPE_CREAR_URL` con la URL de `crear_pago`. En Android físico usa una dirección accesible desde el teléfono. Para que Checkout regrese a Flutter web local, configura `STRIPE_WEB_RETURN_URL` en `functions/.env.local` con la URL local de la app web, usando un puerto fijo.

## Comprobaciones posteriores

En modo prueba, completa un pago con una tarjeta de prueba de Stripe y repite con una tarjeta rechazada. Comprueba en Firestore que el webhook confirma únicamente el pago válido. El retorno de Checkout por sí solo no cambia el estado del pedido.
