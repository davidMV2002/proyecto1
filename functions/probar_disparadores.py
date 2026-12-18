"""Prueba local del disparador y de la lógica de limpieza."""

import argparse
import os
import time
from datetime import datetime, timedelta, timezone
from uuid import uuid4


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--limpiar", action="store_true",
        help="Ejecuta la limpieza de todos los registros antiguos del emulador demo.",
    )
    args = parser.parse_args()

    # La prueba solo utiliza el emulador local y un proyecto de demostración.
    host = os.environ.get("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")
    if host not in ("127.0.0.1:8080", "localhost:8080"):
        raise SystemExit("Esta prueba solo admite el emulador local en el puerto 8080.")
    os.environ["FIRESTORE_EMULATOR_HOST"] = host

    from google.auth.credentials import AnonymousCredentials
    from google.cloud import firestore
    from tareas_comparaciones import limpiar_comparaciones

    db = firestore.Client(project="demo-proyecto1", credentials=AnonymousCredentials())
    identificador = f"prueba-{uuid4().hex}"
    original = db.collection("comparaciones_paises").document(identificador)
    resumen = db.collection("resumenes_comparaciones").document(identificador)
    ahora = datetime.now(timezone.utc)
    datos = {"paises": [{"nombre": "España", "poblacion": 48},
                        {"nombre": "Portugal", "poblacion": 10}]}
    try:
        original.set({**datos, "creada_en": ahora})
        for _ in range(30):
            if resumen.get().exists:
                print("Disparador: resumen creado.")
                break
            time.sleep(1)
        else:
            raise RuntimeError("No apareció el resumen. Revisa los registros del emulador.")
        if args.limpiar:
            original.set({**datos, "creada_en": ahora - timedelta(days=8)})
            cantidad = limpiar_comparaciones(db, ahora)
            print(f"Lógica programada: {cantidad} comparaciones antiguas eliminadas.")
    finally:
        original.delete()
        resumen.delete()


if __name__ == "__main__":
    main()
