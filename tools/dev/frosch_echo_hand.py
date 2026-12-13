# Hand-Messung der Echo-Posen fuer make_frosch_echo.py: HAND[streifen][bild] = (x, y, rot, s, ov).
# Halspunkt im 96er Bild, Neigung (Grad), Kopfgroesse, Tiefe. Nur die Bilder, in denen die Rechnung
# (engste Stelle unter der Kapuze) nicht passt: Die Lache, die zur Gestalt waechst oder zerfliesst. Dort
# waechst der Kopf aus dem Koerper (klein, tief im Klecks) statt aufzuspringen.
HAND = {
    "echo_spawn": {
        1: (40.5, 66.0, 0.0, 0.30, 1.0),
        2: (39.0, 55.0, 0.0, 0.64, 2.0),
    },
    "echo_dissolve": {
        3: (38.5, 56.0, 0.0, 0.64, 2.0),
        4: (39.5, 59.0, 0.0, 0.30, 1.0),
    },
}
