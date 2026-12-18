"""Compara 50 peticiones HTTP con 50 escrituras sin transacción en el emulador."""

import json
import os
import time
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from threading import Barrier
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from uuid import uuid4

N = 50
PROYECTO = "demo-proyecto1"
URL = f"http://127.0.0.1:5001/{PROYECTO}/us-central1/comparar_poblaciones"


def post_json(url, datos, token=None):
    cabeceras = {"Content-Type": "application/json"}
    if token:
        cabeceras["Authorization"] = f"Bearer {token}"
    peticion = Request(url, json.dumps(datos).encode(), cabeceras, method="POST")
    with urlopen(peticion, timeout=180) as respuesta:
        return json.load(respuesta)


def enviar(operacion_id, token, barrera=None):
    datos = {"operacion_id": operacion_id, "paises": [
        {"nombre": "España", "poblacion": 48000000},
        {"nombre": "Portugal", "poblacion": 10000000},
    ]}
    if barrera:
        barrera.wait(timeout=60)
    for intento in range(4):
        try:
            return post_json(URL, datos, token)
        except HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or intento == 3:
                raise
        except (URLError, TimeoutError):
            if intento == 3:
                raise
        # Repetir con el mismo ID evita contar dos veces una respuesta perdida.
        time.sleep(0.5 * (2 ** intento))


def incrementar_sin_transaccion(referencia, barrera):
    anterior = referencia.get().to_dict()["total"]
    # Todas las tareas leen antes de que cualquiera escriba.
    barrera.wait(timeout=120)
    referencia.set({"total": anterior + 1})


def main():
    host = os.environ.get("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")
    if host not in ("127.0.0.1:8080", "localhost:8080"):
        raise SystemExit("Solo se permite el emulador local en el puerto 8080.")
    os.environ["FIRESTORE_EMULATOR_HOST"] = host

    from google.auth.credentials import AnonymousCredentials
    from google.cloud import firestore
    from transacciones_comparaciones import id_contador

    db = firestore.Client(project=PROYECTO, credentials=AnonymousCredentials())
    sesion = post_json(
        "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key",
        {"returnSecureToken": True},
    )
    token, uid = sesion["idToken"], sesion["localId"]
    operaciones = [uuid4().hex for _ in range(N)]
    barrera = Barrier(N)
    inicio = time.monotonic()
    with ThreadPoolExecutor(max_workers=N) as executor:
        futuros = [executor.submit(enviar, op, token, barrera) for op in operaciones]
        resultados = [f.result() for f in futuros]
    contador = db.collection("estadisticas_comparaciones").document(id_contador(uid))
    total = contador.get().to_dict()["total"]
    enviar(operaciones[0], token)
    tras_repetir = contador.get().to_dict()["total"]
    print(f"Con transacción: {len(resultados)} respuestas, contador={total}, "
          f"tras repetir una petición={tras_repetir}, "
          f"tiempo={time.monotonic() - inicio:.2f} s")

    referencia = db.collection("pruebas_concurrencia").document(uuid4().hex)
    referencia.set({"total": 0})
    barrera = Barrier(N)
    with ThreadPoolExecutor(max_workers=N) as executor:
        futuros = [executor.submit(incrementar_sin_transaccion, referencia, barrera)
                   for _ in range(N)]
        for futuro in futuros:
            futuro.result()
    sin_transaccion = referencia.get().to_dict()["total"]
    print(f"Sin transacción: {N} incrementos, contador={sin_transaccion}.")
    referencia.delete()
    if total != N or tras_repetir != N or sin_transaccion != 1:
        raise AssertionError("Los contadores no coinciden con el resultado esperado.")


if __name__ == "__main__":
    main()
