# ASSET_SOURCES – PARKWERK

Regel (GDD): Für Hauptobjekte nur echte, lizenzierte Assets aus
dokumentierten Quellen. Jede Quelle wird hier mit Lizenz und Verwendungs-
zweck eingetragen, bevor das Asset ins Projekt kommt. Prozedurale
Platzhalter sind nur für Tech-Spikes erlaubt und müssen als solche
erkennbar benannt sein (`Placeholder_`-Präfix in Szenen).

## Stand Phase 0 (2026-12-20)

**Die Phase-0-Testszene selbst nutzt keine externen Assets.** Sie besteht
ausschließlich aus Godot-eigenen Primitiven (BoxMesh, CylinderMesh,
SphereMesh, CapsuleMesh, TorusMesh) mit prozeduralen Farbmaterialien —
alle Knoten tragen das Präfix `Placeholder_` bzw. werden von
`park_layout.gd` / `guest.gd` als Platzhalter erzeugt.

**Korrektur/Ergänzung (2026-12-20, abends):** Im Projektordner liegt
inzwischen ein `Assets/`-Ordner (~67 MB), der parallel zur Phase-0-Arbeit
angelegt wurde und im Windows-Export mitgepackt wird:

| # | Quelle | Lizenz | Inhalt | Eingetragen |
|---|---|---|---|---|
| 1 | Poly Haven (`Assets/Models/PolyHaven/`) | CC0 (Poly-Haven-Lizenz) | 10 Modelle (Bäume, Bank, Pflanzkasten, Straßenlampen, Picknicktisch, je 1K-glTF) | 2026-12-20 |
| 2 | ambientCG (`Assets/Textures/ambientCG/`) | CC0 | PBR-Texturen 1K (Asphalt019, Concrete034, Grass001, MetalPlates013, Tiles107, WoodFloor051, PavingStones u. a.) | 2026-12-20 |
| 3 | `Assets/Audio/Ambience/` | Quelle im Einzelnen zu verifizieren | birds-isaiah658.ogg, crowd_shouting.ogg, generator_loop.wav, wind_woosh_loop.ogg | 2026-12-20 |

Diese Assets sind **noch nicht in die Testszene eingebunden** (kein Knoten
referenziert sie); ihre inhaltliche Prüfung (Stil, Maßstab, LODs) und die
Einbindung sind eigene Schritte. Die Audio-Herkunft ist vor produktiver
Nutzung einzeln zu verifizieren und hier nachzutragen.

Hinweis: Die ursprünglich im GDD genannten Fab-/UE-Quellen gelten seit dem
Engine-Wechsel auf Godot (2026-12-20, siehe `build/PROGRESS.md`) nicht mehr;
die Quellen- und Lizenzpflicht bleibt unverändert bestehen.
