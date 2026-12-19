"""Genera la configuración web local desde las opciones de FlutterFire."""

import json
import re
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]


def main():
    origen = (RAIZ / "lib/firebase_options.dart").read_text(encoding="utf-8")
    bloque = re.search(
        r"static const FirebaseOptions web = FirebaseOptions\((.*?)\n\s*\);",
        origen, re.DOTALL,
    )
    if not bloque:
        raise SystemExit("No se encontró la configuración web de FlutterFire.")
    campos = dict(re.findall(r"(\w+):\s*'([^']*)'", bloque.group(1)))
    requeridos = ("apiKey", "appId", "messagingSenderId", "projectId")
    if not all(campos.get(nombre) for nombre in requeridos):
        raise SystemExit("Faltan campos de la configuración web.")
    destino = RAIZ / "web/firebase-messaging-config.js"
    destino.write_text(
        "// Generado localmente. No subir al repositorio.\n"
        + "self.FIREBASE_CONFIG = " + json.dumps(campos, ensure_ascii=False) + ";\n",
        encoding="utf-8",
    )
    print("Configuración web local generada.")


if __name__ == "__main__":
    main()
