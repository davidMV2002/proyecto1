"""Pagos de prueba para una entrada al evento cultural."""

import os
import re
from hashlib import sha256
from urllib.parse import urlencode

import stripe
from firebase_admin import auth, firestore
from firebase_functions import https_fn, options
from google.api_core.exceptions import AlreadyExists
from google.cloud import firestore as cloud_firestore

IMPORTE = 500  # Céntimos de euro. El cliente no decide el precio.
MONEDA = "eur"


def _respuesta(datos, estado):
    import json
    return https_fn.Response(json.dumps(datos), status=estado, content_type="application/json")


def _clave_prueba():
    clave = os.environ.get("STRIPE_SECRET_KEY", "")
    if not clave.startswith(("sk_test_", "rk_test_")):
        raise RuntimeError("Configura una clave secreta de prueba de Stripe.")
    return clave


@https_fn.on_request(max_instances=3, secrets=["STRIPE_SECRET_KEY"],
                     cors=options.CorsOptions(cors_origins="*", cors_methods=["post"]))
def crear_pago(req: https_fn.Request) -> https_fn.Response:
    """Crea un pago autenticado con precio fijado por el servidor."""
    if req.method != "POST":
        return _respuesta({"error": "Método no permitido."}, 405)
    cabecera = req.headers.get("Authorization", "")
    if not cabecera.startswith("Bearer "):
        return _respuesta({"error": "Inicia sesión."}, 401)
    try:
        uid = auth.verify_id_token(cabecera[7:])["uid"]
    except (ValueError, auth.InvalidIdTokenError):
        return _respuesta({"error": "Sesión inválida."}, 401)
    datos = req.get_json(silent=True)
    if not isinstance(datos, dict):
        return _respuesta({"error": "JSON inválido."}, 400)
    operacion = datos.get("operacion_id")
    plataforma = datos.get("plataforma")
    if not isinstance(operacion, str) or not re.fullmatch(r"[0-9a-f]{32}", operacion):
        return _respuesta({"error": "Operación inválida."}, 400)
    if plataforma not in ("web", "movil"):
        return _respuesta({"error": "Plataforma inválida."}, 400)

    pedido_id = sha256(f"{uid}:{operacion}".encode()).hexdigest()
    ref = firestore.client().collection("pedidos_stripe").document(pedido_id)
    previo = ref.get()
    if previo.exists and previo.to_dict()["plataforma"] != plataforma:
        return _respuesta({"error": "Operación ya utilizada."}, 409)
    clave = _clave_prueba()
    try:
        if previo.exists:
            stripe_id = previo.to_dict()["stripe_id"]
            objeto = (stripe.checkout.Session.retrieve(stripe_id, api_key=clave)
                      if plataforma == "web" else stripe.PaymentIntent.retrieve(stripe_id, api_key=clave))
        elif plataforma == "web":
            retorno = os.environ.get("STRIPE_WEB_RETURN_URL", "https://proyecto1-98a31.web.app/")
            separador = "&" if "?" in retorno else "?"
            objeto = stripe.checkout.Session.create(
                api_key=clave, idempotency_key=f"pedido-{pedido_id}", mode="payment",
                payment_method_types=["card"],
                line_items=[{"price_data": {"currency": MONEDA, "unit_amount": IMPORTE,
                            "product_data": {"name": "Entrada al evento cultural"}}, "quantity": 1}],
                metadata={"pedido_id": pedido_id},
                success_url=retorno + separador + urlencode({"pago": "regreso", "pedido": pedido_id}),
                cancel_url=retorno + separador + urlencode({"pago": "cancelado", "pedido": pedido_id}),
            )
        else:
            objeto = stripe.PaymentIntent.create(
                api_key=clave, idempotency_key=f"pedido-{pedido_id}", amount=IMPORTE,
                currency=MONEDA, payment_method_types=["card"], metadata={"pedido_id": pedido_id},
            )
        if not previo.exists:
            try:
                ref.create({"uid": uid, "plataforma": plataforma, "stripe_id": objeto.id,
                            "importe": IMPORTE, "moneda": MONEDA, "estado": "pendiente",
                            "creado_en": firestore.SERVER_TIMESTAMP})
            except AlreadyExists:
                pass  # Otra petición con el mismo identificador ya lo creó.
    except stripe.StripeError:
        return _respuesta({"error": "Stripe no pudo crear el pago de prueba."}, 502)
    return _respuesta({"pedido_id": pedido_id, "url": objeto.url if plataforma == "web" else None,
                       "client_secret": objeto.client_secret if plataforma == "movil" else None}, 200)


@cloud_firestore.transactional
def _confirmar(transaction, ref, stripe_id, importe, moneda, plataforma, estado):
    documento = ref.get(transaction=transaction)
    if not documento.exists:
        return False
    pedido = documento.to_dict()
    if (pedido["stripe_id"] != stripe_id or pedido["importe"] != importe or
            pedido["moneda"] != moneda or pedido["plataforma"] != plataforma):
        return False
    # Un evento repetido o tardío jamás revierte un pedido ya pagado.
    if pedido["estado"] != "pagado":
        transaction.update(ref, {"estado": estado, "actualizado_en": cloud_firestore.SERVER_TIMESTAMP})
    return True


@https_fn.on_request(max_instances=3, secrets=["STRIPE_WEBHOOK_SECRET"])
def webhook_stripe(req: https_fn.Request) -> https_fn.Response:
    """Solo un evento firmado por Stripe puede confirmar el pedido."""
    if req.method != "POST":
        return _respuesta({"error": "Método no permitido."}, 405)
    secreto = os.environ.get("STRIPE_WEBHOOK_SECRET", "")
    if not secreto:
        return _respuesta({"error": "Webhook sin configurar."}, 503)
    try:
        evento = stripe.Webhook.construct_event(req.get_data(), req.headers.get("Stripe-Signature", ""), secreto)
    except (ValueError, stripe.SignatureVerificationError):
        return _respuesta({"error": "Firma inválida."}, 400)
    if evento.get("livemode"):
        return _respuesta({"error": "Solo se admiten pagos de prueba."}, 400)
    tipo = evento["type"]
    objeto = evento["data"]["object"]
    if tipo in ("checkout.session.completed", "checkout.session.async_payment_succeeded"):
        if objeto.get("payment_status") != "paid":
            return _respuesta({"recibido": True}, 200)
        plataforma, estado = "web", "pagado"
        importe = objeto.get("amount_total")
    elif tipo in ("payment_intent.succeeded", "payment_intent.payment_failed"):
        plataforma = "movil"
        estado = "pagado" if tipo == "payment_intent.succeeded" else "fallido"
        importe = objeto.get("amount_received") if estado == "pagado" else objeto.get("amount")
    else:
        return _respuesta({"recibido": True}, 200)
    pedido_id = (objeto.get("metadata") or {}).get("pedido_id", "")
    if not re.fullmatch(r"[0-9a-f]{64}", pedido_id):
        return _respuesta({"recibido": True}, 200)
    db = firestore.client()
    ref = db.collection("pedidos_stripe").document(pedido_id)
    if not _confirmar(db.transaction(), ref, objeto["id"], importe, objeto.get("currency"), plataforma, estado):
        return _respuesta({"error": "El evento no coincide con el pedido."}, 409)
    return _respuesta({"recibido": True}, 200)
