"""Funciones de Firebase de la fase 3."""

from firebase_admin import initialize_app
from firebase_functions import https_fn


# Inicializa el SDK para las funciones que usarán Firestore.
initialize_app()

# Se importa la función para que Firebase la registre al cargar el módulo.
from paises_http import comparar_poblaciones
from tareas_comparaciones import limpiar_comparaciones_diarias, resumir_comparacion
from notificaciones_fcm import registrar_dispositivo
from pagos_stripe import crear_pago, webhook_stripe


@https_fn.on_request(max_instances=3)
def salud(req: https_fn.Request) -> https_fn.Response:
    """Indica si el servicio está activo, sin consultar datos de usuarios."""
    if req.method != "GET":
        return https_fn.Response(
            '{"error":"Método no permitido"}',
            status=405,
            content_type="application/json",
            headers={"Allow": "GET"},
        )
    return https_fn.Response(
        '{"estado":"ok"}',
        status=200,
        content_type="application/json",
    )
