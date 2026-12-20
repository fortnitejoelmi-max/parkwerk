# PARKWERK – Asset-Lizenzen

Alle Inhalte in diesem Ordner sind **CC0 1.0 Universal (Public Domain)** – frei verwendbar,
auch kommerziell, keine Namensnennung erforderlich (wird aber aus Fairness hier dokumentiert).
Download-Datum für alle Pakete: **2026-12-20**.

## Texturen

### ambientCG (CC0) – `Textures/ambientCG/`
Quelle: https://ambientcg.com – Lizenz: CC0 (https://ambientcg.com/index.php?info=license)

| Set | Inhalt | Verwendung im Spiel |
|---|---|---|
| PavingStones131 (1K JPG) | Pflastersteine, PBR (Color/NormalGL/Roughness/AO/Displacement) | Hauptweg / Plätze |
| Asphalt019 (1K JPG) | Asphalt, PBR | Servicewege, Parkplatz, Stationsboden |
| Grass001 (1K JPG) | Gras, PBR | Parkgrund / Grünflächen |
| WoodFloor051 (1K JPG) | Holzboden, PBR | Kiosk-/Standböden, Stege |
| MetalPlates013 (1K JPG) | Metallplatten, PBR (inkl. Metalness) | Achterbahn-Station, Fahrgeschäfte |
| Tiles107 (1K JPG) | Fliesen, PBR | Shop-/Kiosk-Wände und -Böden |
| Concrete034 (1K JPG) | Beton, PBR | Fundamente, Eingang, Mauern |

### Poly Haven (CC0) – `Textures/PolyHaven/`
Quelle: https://polyhaven.com – Lizenz: CC0 (https://polyhaven.com/license)
Je Set 1K JPG: Diffuse, Normal (OpenGL), Roughness, ARM (AO/Rough/Metal).

| Set | Verwendung im Spiel |
|---|---|
| square_cobblestone | Hauptweg (Alternative zu PavingStones131) |
| herringbone_pavement | Nebenwege / Plätze |
| asphalt_01 | Servicewege |
| leafy_grass | Grünflächen (Alternative zu Grass001) |
| wood_planks | Holzstege, Standverkleidung |
| metal_plate | Stationen, Zäune, Fahrgeschäft-Teile |
| stone_pavers | Steinwege, Eingangsbereich |
| clay_roof_tiles | Dächer von Kiosk / Food-Stand / Shops |

## Modelle

### Kenney (CC0) – `Models/Kenney/`
Quelle: https://kenney.nl – bezogen über OpenGameArt.org (identische Original-Pakete).
Lizenz: CC0 (https://creativecommons.org/publicdomain/zero/1.0/)

| Paket | Version | Inhalt |
|---|---|---|
| Nature Kit | 2.1 | 329 GLB-Modelle: Bäume, Felsen, Brücken, Zäune, Pflanzen u. a. (Ordner `Models/GLTF format/`) |
| City Kit (Commercial) | 2.1 | 41 GLB-Gebäude (building-a …) für Shops / Parkgebäude |
| City Kit (Suburban) | 2.0 | 40 GLB-Gebäude (building-type-a …) für Kiosk / Stände / Eingangsgebäude |

Hinweis: Die Kenney-Pakete enthalten zusätzlich FBX/OBJ/DAE/STL-Varianten derselben Modelle.
Für Godot nur die GLB-Dateien verwenden; die übrigen Format-Ordner können später gelöscht werden.

### Poly Haven (CC0) – `Models/PolyHaven/`
Quelle: https://polyhaven.com – Lizenz: CC0. glTF 1K (`.gltf` + `.bin` + `textures/`), verifizierte Dateigrößen laut Poly-Haven-API.

Enthalten (13 Modelle): painted_wooden_bench, wooden_picnic_table, outdoor_table_chair_set_01,
modular_street_seating, street_lamp_01, street_lamp_02, planter_box_01, potted_plant_01,
wooden_crate_01, wine_barrel_01, large_iron_gate, modular_chainlink_fence, rock_face_01.

**Bewusst NICHT übernommen:** Die Poly-Haven-Fotogrammetrie-Bäume (fir_tree_01, pine_tree_01,
island_tree_02, jacaranda_tree, tree_small_02) haben .bin-Dateien von 41–949 MB pro Baum –
für ein Spielpaket unbrauchbar. Bäume kommen stattdessen aus dem Kenney Nature Kit (leichtgewichtig).

## Audio

### Kenney (CC0) – `Audio/Kenney/`
Quelle: https://kenney.nl – bezogen über OpenGameArt.org. Lizenz: CC0.

| Paket | Inhalt |
|---|---|
| UI_SFX_Set (51 UI Sound Effects) | 51 WAV: Klicks, Maus-Klicks, Schalter-/Switch-Geräusche |
| RPGsounds_Kenney (50 RPG Sound Effects) | 51 OGG: u. a. handleCoins.ogg / handleCoins2.ogg (Münzen/Kasse), Türen, Stoff, Bücher |

### OpenGameArt – Einzeldateien (CC0) – `Audio/Ambience/`
| Datei | Werk / Autor | Lizenz | OGA-Seite |
|---|---|---|---|
| crowd_shouting.ogg | „Crowd Shouting/Speaking Ambience“ – StarNinjas | CC0 | https://opengameart.org/content/crowd-shoutingspeaking-ambience |
| birds-isaiah658.ogg | „Ambient Bird Sounds“ – isaiah658 | CC0 | https://opengameart.org/content/ambient-bird-sounds |
| wind_woosh_loop.ogg | „wind whoosh loop“ – SketchMan3 | CC0 | https://opengameart.org/content/wind-whoosh-loop |
| generator_loop.wav | „Steam boiler sound loop“ – bart | CC0 | https://opengameart.org/content/steam-boiler-sound-loop |

## Nicht enthalten / Lücken
- **Wasser-Textur:** Kein passendes CC0-PBR-Wassermaterial bei ambientCG/Poly Haven gefunden –
  Wasser im Spiel über Godot-Shader/Standardmaterial lösen.
- **Echte Fahrgeschäft-Modelle (Riesenrad/Achterbahn als Modell):** In keinem der CC0-Pakete enthalten –
  Fahrgeschäfte werden aus Primitiven/Kenney-Teilen gebaut oder prozedural modelliert.
- **Fahrgeschäft-Soundloops:** Kein seriöses CC0-Paket gefunden; als Ersatz liegt der
  Maschinen-Loop `generator_loop.wav` bei (z. B. für Station/Antrieb).
