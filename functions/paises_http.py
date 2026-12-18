"""Entradas HTTP de la comparación de países."""

import json

from firebase_functions import https_fn, options

from comparacion_paises import comparar_paises


def respuesta_json(datos: dict, estado: int) -> https_fn.Response:
    """Devuelve una respuesta JSON para los clientes HTTP."""
    return https_fn.Response(
        json.dumps(datos, ensure_ascii=False),
        status=estado,
        content_type="application/json; charset=utf-8",
    )


@https_fn.on_request(max_instances=3, cors=options.CorsOptions(
    cors_origins="*", cors_methods=["post"],
))
def comparar_poblaciones(req: https_fn.Request) -> https_fn.Response:
    """Compara datos enviados por la app para mostrarlos en pantalla."""
    if req.method != "POST":
        return respuesta_json({"error": "Método no permitido."}, 405)
    if req.content_length is not None and req.content_length > 16384:
        return respuesta_json({"error": "Petición demasiado grande."}, 413)
    datos = req.get_json(silent=True)
    if not isinstance(datos, dict):
        return respuesta_json({"error": "Se esperaba un objeto JSON."}, 400)
    try:
        resultado = comparar_paises(datos.get("paises"))
    except ValueError as error:
        return respuesta_json({"error": str(error)}, 400)
    return respuesta_json(resultado, 200)
