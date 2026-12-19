"""Comprueba rutas locales sin crear pedidos ni enviar notificaciones."""

import argparse
import http.client
import json
import re
import sys
from datetime import datetime


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", default="demo-proyecto1", help="ID del proyecto del emulador")
    parser.add_argument("--port", type=int, default=5001)
    parser.add_argument("--stripe", action="store_true", help="Comprueba también la firma inválida del webhook")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-z][a-z0-9-]{4,28}[a-z0-9]", args.project):
        parser.error("ID de proyecto inválido.")

    base = f"/{args.project}/us-central1"
    # Las peticiones sin sesión deben rechazarse antes de escribir en Firestore.
    casos = [
        ("GET", "salud", None, {}, 200),
        ("POST", "comparar_poblaciones", "{}", {}, 401),
        ("POST", "registrar_dispositivo", "{}", {}, 401),
        ("POST", "crear_pago", "{}", {}, 401),
    ]
    if args.stripe:
        casos.append(("POST", "webhook_stripe", "{}", {"Stripe-Signature": "t=0,v1=invalida"}, 400))

    fallos = 0
    print(f"Comprobación local · {datetime.now().astimezone().isoformat(timespec='seconds')}")
    for metodo, ruta, cuerpo, cabeceras, esperado in casos:
        conexion = http.client.HTTPConnection("127.0.0.1", args.port, timeout=15)
        try:
            headers = {"Content-Type": "application/json", **cabeceras}
            conexion.request(metodo, f"{base}/{ruta}", body=cuerpo, headers=headers)
            respuesta = conexion.getresponse()
            contenido = respuesta.read()
            correcto = respuesta.status == esperado
            if ruta == "salud" and correcto:
                try:
                    correcto = json.loads(contenido).get("estado") == "ok"
                except (ValueError, AttributeError):
                    correcto = False
            print(f"{'OK' if correcto else 'FALLO'} {metodo} {ruta}: HTTP {respuesta.status} (esperado {esperado})")
            fallos += not correcto
        except (OSError, http.client.HTTPException) as error:
            print(f"FALLO {metodo} {ruta}: {type(error).__name__}")
            fallos += 1
        finally:
            conexion.close()
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
