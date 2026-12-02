# Sterne, tintige Fassung mit drei verschiedenen Sternen

Ersetzt die Stern-Dateien aus `4_effekte_menue/effekte/` des Grafikpakets. Jeder der
drei Plätze hat jetzt seinen eigenen Stern:

| Platz | Stern | leer | voll | Plopp |
|---|---|---|---|---|
| links | Geschafft | `stern_1_leer.png` | `stern_1_voll.png` | `stern_1_plopp.png` |
| Mitte | Sparsam | `stern_2_leer.png` | `stern_2_voll.png` | `stern_2_plopp.png` |
| rechts | Tropfen | `stern_3_leer.png` | `stern_3_voll_blau.png` | `stern_3_plopp_blau.png` |

`stern_3_voll.png` und `stern_3_plopp.png` sind derselbe rechte Stern in Schwarz, falls
der Tropfen-Stern nicht blau sein soll.

- Leer und voll: 260 x 260. Plopp: 8 Bilder zu je 300 x 300, 18 fps, einmal. Bild 3 ist
  der Aufschlag mit den meisten Spritzern, danach laufen Tropfen und Wischer aus. Am
  Ende steht das passende `_voll`-Bild.
- Die alten Dateien (`stern_leer`, `stern_voll`, `stern_voll_blau`, `stern_plopp`,
  `stern_plopp_blau`) entfallen. Überall, wo sie verwendet werden (Levelende, Levelkarte,
  Erklärkarte "Sterne"), kommt der Stern des jeweiligen Platzes hin.
- Nach der Bildmitte ausrichten, nicht nach dem sichtbaren Rand. Etwas Abstand lassen,
  die Wischer von Stern 1 und 3 laufen nach außen, der von Stern 2 nach unten.
- Der leere Stern bleibt unter dem vollen liegen, der volle ploppt darüber.
