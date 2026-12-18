"""Pruebas del cálculo sin necesidad de arrancar Firebase."""

import unittest

from comparacion_paises import comparar_paises


class ComparacionPaisesTest(unittest.TestCase):
    def test_ordena_y_calcula_diferencia(self):
        resultado = comparar_paises([
            {"nombre": "Portugal", "poblacion": 10},
            {"nombre": "España", "poblacion": 48},
        ])
        self.assertEqual(resultado["paises"][0]["nombre"], "España")
        self.assertEqual(resultado["diferencia"], 38)

    def test_rechaza_poblacion_invalida(self):
        with self.assertRaises(ValueError):
            comparar_paises([
                {"nombre": "España", "poblacion": True},
                {"nombre": "Portugal", "poblacion": 10},
            ])
