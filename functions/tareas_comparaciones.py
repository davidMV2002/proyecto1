"""Disparador y mantenimiento de las comparaciones de países."""

from datetime import datetime, timedelta, timezone

from firebase_admin import firestore
from firebase_functions import firestore_fn, scheduler_fn

from comparacion_paises import comparar_paises
from notificaciones_fcm import avisar_resumen


@firestore_fn.on_document_created(
    document="comparaciones_paises/{comparacionId}", max_instances=3,
)
def resumir_comparacion(event: firestore_fn.Event) -> None:
    """Genera un resumen al crear una comparación."""
    if event.data is None:
        return
    datos = event.data.to_dict() or {}
    try:
        resultado = comparar_paises(datos.get("paises"))
    except ValueError:
        # Los documentos inválidos no generan resúmenes.
        return

    # El ID fijo evita duplicar el resumen si el evento se entrega de nuevo.
    referencia = firestore.client().collection("resumenes_comparaciones").document(
        event.params["comparacionId"]
    )
    referencia.set({
        "nombres": [pais["nombre"] for pais in resultado["paises"]],
        "diferencia": resultado["diferencia"],
        "creada_en": datos.get("creada_en"),
    })
    uid = datos.get("uid")
    if isinstance(uid, str) and uid:
        avisar_resumen(firestore.client(), uid, event.params["comparacionId"])


def limpiar_comparaciones(db, ahora: datetime) -> int:
    """Borra hasta 200 comparaciones de más de siete días y sus resúmenes."""
    limite = ahora - timedelta(days=7)
    documentos = list(
        db.collection("comparaciones_paises")
        .where("creada_en", "<", limite)
        .limit(200)
        .stream()
    )
    if not documentos:
        return 0
    lote = db.batch()
    for documento in documentos:
        lote.delete(documento.reference)
        lote.delete(db.collection("resumenes_comparaciones").document(documento.id))
    lote.commit()
    return len(documentos)


@scheduler_fn.on_schedule(schedule="every day 03:00", max_instances=1)
def limpiar_comparaciones_diarias(event: scheduler_fn.ScheduledEvent) -> None:
    """Elimina diariamente el historial antiguo. El horario predeterminado es UTC."""
    eliminadas = limpiar_comparaciones(firestore.client(), datetime.now(timezone.utc))
    print(f"Comparaciones antiguas eliminadas: {eliminadas}")
