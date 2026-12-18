"""Registro de dispositivos y envío de avisos de comparaciones."""

import json
import os
from hashlib import sha256

from firebase_admin import auth, firestore, messaging
from firebase_functions import https_fn, options


def referencia_token(db, uid: str, token: str):
    """Guarda cada dispositivo bajo el perfil del usuario autenticado."""
    identificador = sha256(token.encode("utf-8")).hexdigest()
    return db.collection("Perfiles").document(uid).collection("tokens_fcm").document(identificador)


def respuesta(datos, estado):
    return https_fn.Response(json.dumps(datos), status=estado, content_type="application/json")


@https_fn.on_request(max_instances=3, cors=options.CorsOptions(
    cors_origins="*", cors_methods=["post"],
))
def registrar_dispositivo(req: https_fn.Request) -> https_fn.Response:
    """Registra o retira un token del usuario de la sesión."""
    if req.method != "POST":
        return respuesta({"error": "Método no permitido."}, 405)
    cabecera = req.headers.get("Authorization", "")
    if not cabecera.startswith("Bearer "):
        return respuesta({"error": "Se requiere autenticación."}, 401)
    try:
        uid = auth.verify_id_token(cabecera[7:])["uid"]
    except (ValueError, auth.InvalidIdTokenError):
        return respuesta({"error": "Sesión inválida."}, 401)
    if req.content_length is not None and req.content_length > 8192:
        return respuesta({"error": "Petición demasiado grande."}, 413)
    datos = req.get_json(silent=True)
    if not isinstance(datos, dict):
        return respuesta({"error": "JSON inválido."}, 400)
    token = datos.get("token")
    if not isinstance(token, str) or not 20 <= len(token) <= 4096:
        return respuesta({"error": "Token inválido."}, 400)
    accion = datos.get("accion", "registrar")
    if accion not in ("registrar", "eliminar"):
        return respuesta({"error": "Acción inválida."}, 400)
    ref = referencia_token(firestore.client(), uid, token)
    if accion == "eliminar":
        ref.delete()
    else:
        ref.set({"token": token, "actualizado_en": firestore.SERVER_TIMESTAMP})
    return respuesta({"estado": "ok"}, 200)


def avisar_resumen(db, uid: str, comparacion_id: str) -> None:
    """Envía el aviso únicamente a los dispositivos del solicitante."""
    # FCM es un servicio real. El proyecto demo no puede enviar notificaciones.
    if os.environ.get("GCLOUD_PROJECT", "").startswith("demo-"):
        return
    documentos = list(db.collection("Perfiles").document(uid).collection("tokens_fcm").limit(100).stream())
    if not documentos:
        return
    tokens = [doc.to_dict()["token"] for doc in documentos]
    mensaje = messaging.MulticastMessage(
        tokens=tokens,
        notification=messaging.Notification(
            title="Comparación lista", body="Tu resumen de poblaciones ya está disponible.",
        ),
        webpush=messaging.WebpushConfig(fcm_options=messaging.WebpushFCMOptions(
            link=f"https://proyecto1-98a31.web.app/?notificacion=comparacion&id={comparacion_id}",
        )),
        data={"ruta": "comparacion", "comparacion_id": comparacion_id},
    )
    resultado = messaging.send_each_for_multicast(mensaje)
    for doc, envio in zip(documentos, resultado.responses):
        if isinstance(envio.exception, messaging.UnregisteredError):
            doc.reference.delete()
        elif not envio.success:
            # Evitar registrar tokens de dispositivos en los logs.
            print(f"No se pudo enviar un aviso: {type(envio.exception).__name__}")
