# PARKWERK – Asset-Integration

Stand: 2026-12-20. Alle Assets liegen unter `res://Assets/` und sind CC0 (Details: `Assets/LICENSES.md`).
Dieses Dokument mappt die Platzhalter in `Scenes/Main.tscn` auf echte Inhalte, damit sie
ohne Suchen ausgetauscht werden können. Gesamtgröße `Assets/`: ca. 181 MB.

## 1. Materialien aus Texturen (StandardMaterial3D)

Godot-Konvention: `_Color`/`_diff` = Albedo, `_NormalGL`/`_nor_gl` = Normal Map (OpenGL – passt für Godot),
`_Roughness`/`_rough` = Roughness, `_arm` = AO/Roughness/Metallic-Kanaltextur, `_AmbientOcclusion` = AO.

| Spiel-Objekt | Primär-Set | Pfad | Alternative |
|---|---|---|---|
| Hauptweg (`Placeholder_Path_MainStreet`) | ambientCG PavingStones131 | `Assets/Textures/ambientCG/PavingStones131/` | Poly Haven `square_cobblestone` |
| Nebenwege / Plätze | Poly Haven herringbone_pavement | `Assets/Textures/PolyHaven/herringbone_pavement/` | ambientCG Tiles107 |
| Parkgrund / Rasen | ambientCG Grass001 | `Assets/Textures/ambientCG/Grass001/` | Poly Haven `leafy_grass` |
| Serviceweg / Asphaltflächen | ambientCG Asphalt019 | `Assets/Textures/ambientCG/Asphalt019/` | Poly Haven `asphalt_01` |
| Stationsboden / Fahrgeschäft-Metall | ambientCG MetalPlates013 | `Assets/Textures/ambientCG/MetalPlates013/` (Metalness-Map vorhanden) | Poly Haven `metal_plate` |
| Gebäudewände / Fundamente | ambientCG Concrete034 | `Assets/Textures/ambientCG/Concrete034/` | – |
| Shop-/Kiosk-Innenflächen | ambientCG Tiles107 | `Assets/Textures/ambientCG/Tiles107/` | – |
| Holzböden / Stege / Standverkleidung | ambientCG WoodFloor051 | `Assets/Textures/ambientCG/WoodFloor051/` | Poly Haven `wood_planks` |
| Dächer (Kiosk, Food-Stand, Shops) | Poly Haven clay_roof_tiles | `Assets/Textures/PolyHaven/clay_roof_tiles/` | – |
| Steinwege / Eingang | Poly Haven stone_pavers | `Assets/Textures/PolyHaven/stone_pavers/` | – |

Tiling-Hinweis: Sets sind kachelbar; im Material `UV1 Scale` auf die Fläche abstimmen
(Richtwert: Pflaster/Asphalt 1 Wiederholung pro 4 m, Gras 1 pro 8 m).

## 2. Modelle → Platzhalter

| Platzhalter (Main.tscn) | Ersatz | Pfad |
|---|---|---|
| `Placeholder_Deco_Tree1/Tree2` (Trunk+Top) | Kenney Nature Kit Bäume, z. B. `tree_default.glb`, `tree_pine*.glb`, `tree_cone*.glb`, `tree_blocks*.glb` (329 Modelle zur Auswahl) | `Assets/Models/Kenney/Nature_Kit_(2.1)/Models/GLTF format/` |
| `Placeholder_Shop_FoodStand` | Kenney City Kit (Suburban) Gebäude, z. B. `building-type-a.glb` + Dachmaterial clay_roof_tiles | `Assets/Models/Kenney/kenney_city-kit-suburban_2.0/Models/GLB format/` |
| `Placeholder_Shop_Kiosk` | Kenney City Kit (Suburban), kleineres `building-type-*.glb` | wie oben |
| Größere Shops / Parkgebäude | Kenney City Kit (Commercial) `building-a.glb` … | `Assets/Models/Kenney/kenney_city-kit-commercial_2.1/Models/GLB format/` |
| `Placeholder_Entrance_PillarL/R` + `Beam` | Poly Haven `large_iron_gate` (Eingangstor) oder Nature-Kit-Steinblöcke + Concrete034 | `Assets/Models/PolyHaven/large_iron_gate/` |
| `Placeholder_Ride_FerrisWheel` | **Kein CC0-Modell verfügbar** – aus Primitiven bauen (Felge = Torus, Gondeln = Boxen); Metall: MetalPlates013 | – |
| `Placeholder_Ride_CoasterStation` | Stationsgebäude: Suburban-GLB oder Box + MetalPlates013/WoodFloor051-Materialien | s. o. |
| Sitzgelegenheiten (neu) | Poly Haven `painted_wooden_bench`, `wooden_picnic_table`, `outdoor_table_chair_set_01`, `modular_street_seating` | `Assets/Models/PolyHaven/<name>/` (je `<name>_1k.gltf`) |
| Beleuchtung (neu) | Poly Haven `street_lamp_01` / `street_lamp_02` | `Assets/Models/PolyHaven/street_lamp_0X/` |
| Deko (neu) | Poly Haven `planter_box_01`, `potted_plant_01`, `wooden_crate_01`, `wine_barrel_01`, `rock_face_01`; Nature Kit: Felsen, Blumen, Zäune, Brücken (GLB) | `Assets/Models/PolyHaven/…`, Nature Kit |
| Umzäunung (neu) | Poly Haven `modular_chainlink_fence` | `Assets/Models/PolyHaven/modular_chainlink_fence/` |

Hinweise:
- Poly-Haven-glTFs sind Fotogrammetrie (1K) – für Props/Deko top, als Hero-Objekte schwer.
  Die 5 Riesen-Bäume von Poly Haven wurden bewusst weggelassen (41–949 MB pro .bin).
- Kenney-Modelle sind Low-Poly/stilisiert – stilistisch einheitlich, ideal für Gebäude/Bäume.
  In den Kenney-Ordnern liegen auch FBX/OBJ/DAE/STL – für Godot nur GLB nutzen.

## 3. Audio → Spiel-Ereignisse

| Ereignis | Datei | Pfad |
|---|---|---|
| UI-Klick / Button | `click1.wav` … `click5.wav`, `mouseclick1.wav` | `Assets/Audio/Kenney/UI_SFX_Set/` |
| UI-Schalter / Toggle | `switch1.wav` … `switch38.wav` (Auswahl) | `Assets/Audio/Kenney/UI_SFX_Set/` |
| Kasse / Kauf / Münzen | `handleCoins.ogg`, `handleCoins2.ogg` | `Assets/Audio/Kenney/RPGsounds_Kenney/OGG/` |
| Tür öffnen/schließen (Eingang, Shops) | `doorOpen_*.ogg`, `doorClose_*.ogg` | `Assets/Audio/Kenney/RPGsounds_Kenney/OGG/` |
| Besucher-Atmosphäre (Loop) | `crowd_shouting.ogg` | `Assets/Audio/Ambience/` |
| Vögel / Park-Tag (Loop) | `birds-isaiah658.ogg` | `Assets/Audio/Ambience/` |
| Wind (Loop) | `wind_woosh_loop.ogg` | `Assets/Audio/Ambience/` |
| Maschinen-/Antriebs-Loop (Station) | `generator_loop.wav` | `Assets/Audio/Ambience/` |

Alle Ambience-Dateien sind als Loop gedacht (im AudioStream-Import bzw. per
AudioStreamPlayer mit Loop abspielen). Echte Fahrgeschäft-Loops (Kettenlift, Riesenrad)
gab es in keinem seriösen CC0-Paket – Lücke ist in `Assets/LICENSES.md` vermerkt.

## 4. Schnellstart für den Haupt-Bau (Priorität heute Nacht)

1. Hauptweg-Material aus PavingStones131 bauen, Grundfläche mit Grass001.
2. Bäume: 3–4 Kenney-Nature-GLBs als Szenen instanziieren statt der Platzhalter.
3. Food-Stand/Kiosk: Suburban-GLBs einsetzen, Dach mit clay_roof_tiles.
4. Eingang: large_iron_gate statt der Balken-Platzhalter.
5. Sounds: UI-Klicks + handleCoins an die Economy-Events hängen, crowd/birds als Ambience-Loops.

## 5. Tatsächlich verdrahtet im spielbaren Nacht-Build (Scripts/Game/, 2026-12-20 Nacht)

Abweichend/ergänzend zur Planungs-Matrix oben nutzt die Spielszene
(`Scenes/Parkwerk.tscn`) bereits konkret:

| Inhalt | Verdrahtung |
|---|---|
| ambientCG **Grass001** (Color/NormalGL/Roughness) | Gelände-Material, triplanar — `parkwerk_world_builder.gd::_tex_mat()` |
| ambientCG **Asphalt019** | Straßen-Material, triplanar |
| ambientCG **PavingStones131** | Platz-Material, triplanar |
| Kenney Nature Kit **FBX** `tree_tall/tree_simple/tree_pineRoundA/tree_pineTallA` | Park-Begrünung (Skalierung ≈ 2,9) und Bau-Baum in `parkwerk_factory.gd` (Skalierung 2,8). Hinweis: FBX statt GLB — lädt und rendert in Godot 4.8 einwandfrei; die FBX-Importfarben sind verfälscht (Blatt türkis, Stamm hautfarben), `ParkwerkWorldBuilder.fix_tree_colors()` färbt per Heuristik neu ein (Grün-Kanal dominant = Blatt). |
| Kenney `click1.wav` | UI-Klick (überschreibt Synth-Klick in `parkwerk_sound_bank.gd`) |
| Kenney `handleCoins.ogg` | Kassen-/Kauf-Sound (überschreibt Synth-Coin) |
| `birds-isaiah658.ogg` | Tages-Ambiente (Loop, −32 dB) |

Noch NICHT verdrahtet (bereitliegend): Poly-Haven-Modelle (Bank, Lampe, Tor),
Kenney-City-Kit-Gebäude, WoodFloor051/Concrete034/MetalPlates013/Tiles107,
crowd_shouting/wind/generator-Loops, übrige Kenney-Sound-Sets. Alle übrigen
Spiel-Sounds sind prozedural synthetisiert (Fallback-Kette in der SoundBank).
