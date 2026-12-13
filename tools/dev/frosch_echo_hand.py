# Hand-Messung der Echo-Posen fuer make_frosch_echo.py: HAND[streifen][bild] = (x, y, rot, s, ov).
# Halspunkt im 96er Bild, Neigung (Grad), Kopfgroesse, Tiefe. Nur die Bilder, in denen die Rechnung
# (engste Stelle unter der Kapuze) nicht passt: Die Lache, die zur Gestalt waechst oder zerfliesst. Dort
# waechst der Kopf mit (0,45 in der Lache, 0,9 im Klecks, dann 1): Die Kante des Schnitts liegt unter dem
# Kopf (frosch_hals_check: Lage per Suche, Kante 0).
HAND = {
    "echo_spawn": {
        1: (40.5, 60.5, 0.0, 0.45, 1.0),
        2: (39.0, 54.0, 0.0, 0.95, 8.0),
    },
    "echo_dissolve": {
        3: (40.5, 46.0, 0.0, 0.90, 8.0),
        4: (39.5, 53.5, 0.0, 0.45, 1.0),
    },
    "echo_verlaeuft": {
        2: (49.0, 52.0, 0.0, 0.8, 4.0),
    },
}
