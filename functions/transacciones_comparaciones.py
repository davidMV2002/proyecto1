"""Registro atómico de comparaciones y contador por usuario."""

from hashlib import sha256

from google.cloud import firestore


def id_contador(uid: str) -> str:
    """Genera un identificador de documento seguro a partir del UID."""
    return sha256(uid.encode("utf-8")).hexdigest()


class OperacionEnConflicto(ValueError):
    """El identificador ya se usó con otros datos."""


@firestore.transactional
def _registrar(transaction, contador, comparacion, resultado, uid):
    # Firestore exige completar las lecturas antes de escribir.
    existente = comparacion.get(transaction=transaction)
    if existente.exists:
        datos = existente.to_dict()
        if datos["paises"] != resultado["paises"] or datos["diferencia"] != resultado["diferencia"]:
            raise OperacionEnConflicto("El identificador ya se usó con otros datos.")
        return resultado
    anterior = contador.get(transaction=transaction)
    total = (anterior.to_dict() or {}).get("total", 0)
    transaction.set(contador, {"total": total + 1})
    transaction.set(comparacion, {**resultado, "uid": uid, "creada_en": firestore.SERVER_TIMESTAMP})
    return resultado


def registrar_comparacion(db, uid: str, operacion_id: str, resultado: dict) -> dict:
    """Registra una sola vez cada operación del usuario."""
    identificador = sha256(f"{uid}:{operacion_id}".encode("utf-8")).hexdigest()
    contador = db.collection("estadisticas_comparaciones").document(id_contador(uid))
    comparacion = db.collection("comparaciones_paises").document(identificador)
    return _registrar(db.transaction(max_attempts=20), contador, comparacion, resultado, uid)
