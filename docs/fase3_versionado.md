# Versionado y configuración de la entrega

## Configuración local

Los secretos de Stripe van en `functions/.secret.local` para el emulador. La clave VAPID y la clave publicable de Stripe se pueden pasar a Flutter mediante `--dart-define-from-file=config/local.json`. Usa `config/local.example.json` como plantilla y rellena también las URL que necesites. No incluyas claves secretas en ese JSON.

Conserva una copia privada de `lib/firebase_options.dart` y de la configuración nativa de Firebase. En un equipo nuevo, recupera esos archivos mediante FlutterFire CLI con acceso al proyecto correspondiente. Antes de ejecutar o compilar la web, genera el archivo local del service worker

```powershell
py -3.11 scripts/generar_config_mensajeria.py
```

Los archivos generados y las credenciales se excluyen mediante `.gitignore`. Si alguno ya estaba versionado, ignorarlo no lo retira del índice. Revísalo en el historial antes de cerrar la entrega.

## Antes de etiquetar

1. Revisa los cambios en Android Studio y confirma que no aparecen claves secretas, cuentas de servicio, archivos `.env.local` o `.secret.local`.
2. Comprueba los archivos ya versionados con `git ls-files`. Si un archivo de configuración excluido sigue en el índice, retíralo del índice conservando la copia local. Por ejemplo, `git rm --cached -- lib/firebase_options.dart` si está versionado. Incluye la retirada en un commit.
3. Si una clave secreta se publicó anteriormente, revócala y sustitúyela. Excluir el archivo ahora no elimina el historial.
4. Completa las pruebas y guarda las evidencias del PDF. Haz el último commit de la entrega en la rama de la actividad.
5. En el historial Git de Android Studio, selecciona ese commit y crea la etiqueta `fase-3`. Envía la rama y la etiqueta al remoto. Comprueba en el repositorio remoto que la etiqueta apunta al commit final.

El diagrama de la entrega está en `docs/fase3_arquitectura.md`.

## Revisión del servidor

La definición reutilizable del agente está en `agents/revisor_servidor.toml`. Sus instrucciones y la revisión inicial figuran en `docs/agente_revisor_servidor.md`. La revisión inicial fue estática.

Para usar la definición como agente personalizado de Codex, colócala en `.codex/agents/revisor_servidor.toml` dentro del proyecto cuando tengas habilitada la configuración de agentes. La revisión inicial documentada se hizo sobre el código preparado durante la práctica.
