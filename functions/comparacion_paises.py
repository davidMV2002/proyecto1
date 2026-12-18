"""Cálculo de comparación usado por la función HTTP de países."""


def comparar_paises(paises: object) -> dict:
    """Valida los datos recibidos y compara las poblaciones indicadas."""
    if not isinstance(paises, list) or not 2 <= len(paises) <= 10:
        raise ValueError("Se necesitan entre 2 y 10 países.")

    resultados = []
    for pais in paises:
        if not isinstance(pais, dict):
            raise ValueError("Cada país debe ser un objeto.")
        nombre = pais.get("nombre")
        poblacion = pais.get("poblacion")
        if not isinstance(nombre, str) or not 1 <= len(nombre.strip()) <= 100:
            raise ValueError("El nombre del país no es válido.")
        # En Python los booleanos también son enteros, por eso se usa type.
        if type(poblacion) is not int or not 0 <= poblacion <= 10**12:
            raise ValueError("La población debe ser un entero no negativo.")
        resultados.append({"nombre": nombre.strip(), "poblacion": poblacion})

    resultados.sort(key=lambda pais: pais["poblacion"], reverse=True)
    return {
        "paises": resultados,
        "diferencia": resultados[0]["poblacion"] - resultados[-1]["poblacion"],
    }
