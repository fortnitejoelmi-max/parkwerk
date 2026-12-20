# PIPELINE – PARKWERK (Godot)

Stand: 2026-12-20 · Phase 0 · Pipeline bewiesen + Testpark mit 50 Gästen, Screenshot-Beleg und Phase-0-Export erstellt (Details unten)

## Engine

| Teil | Version / Ort |
|---|---|
| Godot Editor | **4.8.stable.official** (Build `6b1d9928d`) |
| Editor-Binary | `~/workspace/tools/godot/Godot_v4.8-stable_linux.x86_64` |
| Export-Templates | **4.8.stable**, installiert in `~/.local/share/godot/export_templates/4.8.stable/` (2,0 GB, `version.txt` = `4.8.stable` geprüft) |
| Quelle | Offizielle GitHub-Releases `godotengine/godot`, Tag `4.8-stable` |
| Downloads | Editor-ZIP 66.987.858 Bytes · Templates-TPZ 1.351.038.273 Bytes (liegen in `~/workspace/tools/godot/downloads/`) |

## Format-Vorgaben (verbindlich, Nutzer-Entscheidung 2026-12-20)

- **PC:** 16:9, Referenz 1920×1080, Start im **Vollbild** (`window/size/mode=3`), Stretch `canvas_items` / Aspect `expand` (Safe-Area-freundlich für 21:9 und 4:3).
- **Mobile (später):** ebenfalls **16:9 Querformat** (Referenz 1920×1080), adaptives Layout 16:9–20:9.
- Korrektur-Historie: Eine zwischenzeitlich angefragte Mobile-Hochformat-Vorgabe (9:16, 1080×1920) wurde vom Nutzer **am selben Abend zurückgenommen** — es gilt durchgehend 16:9 auf beiden Plattformen. Keine 9:16-Planung übernehmen.

## Renderer-Profile

- **PC:** Forward+ (`renderer/rendering_method="forward_plus"`) — voller Grafikpfad.
- **Mobile:** Compatibility-Renderer, bereits getrennt in `project.godot` hinterlegt (`renderer/rendering_method.mobile="gl_compatibility"`). Mobile-UI/HUD wird später auf Einhand-Bedienung im Querformat ausgelegt (Steuerungszonen an den unteren Bildschirmrändern links/rechts, HUD-Elemente in den Safe Areas).

## Exakte Befehle (von `~/workspace/tycoon-game/project-godot/` aus)

```bash
GODOT=~/workspace/tools/godot/Godot_v4.8-stable_linux.x86_64

# 1) Projekt importieren (Ressourcen + Script-Klassen registrieren)
$GODOT --headless --path . --import --quit

# 2) Testlauf der Hauptszene (180 Frames, danach sauber beenden)
$GODOT --headless --path . --quit-after 180

# 3) Windows-Export (Release)
$GODOT --headless --path . --export-release "Windows Desktop" ~/workspace/tycoon-game/builds/PARKWERK.exe
```

## Bewiesener Stand (2026-12-20)

- ✅ Import: Exit-Code 0, alle 8 Script-Klassen (`ParkwerkPlayer`, `ParkwerkGame`, `ParkwerkBuildingSystem`, `ParkwerkGuestSystem`, `ParkwerkEconomy`, `ParkwerkRideSystem`, `ParkwerkShopSystem`, `ParkwerkAudioSystem`) registriert, Icon importiert.
- ✅ Testlauf: Hauptszene 180 Frames headless gelaufen, Exit-Code 0, **keine Fehler/Warnungen im Log**.
- ✅ Windows-Export: Exit-Code 0. Ergebnis in `~/workspace/tycoon-game/builds/`:
  - `PARKWERK.exe` — 104.544.768 Bytes, verifiziert als echtes **PE32+ x86-64 Windows-Executable**
  - `PARKWERK.pck` — 30.292 Bytes
- ✅ rcedit-Schritt: Im Preset ist `application/modify_resources=false` gesetzt — der Export braucht dadurch kein rcedit (Icon-/Versionsinfo-Anpassung der .exe ist damit deaktiviert; Kosmetik, kein Funktionsverlust). Preset-Datei: `export_presets.cfg`.

## Stolperfalle (dokumentiert)

- `/tmp` ist auf dieser VM eine **512-MB-tmpfs** — die 1,35-GB-Templates-TPZ dort zu entpacken scheitert mit „disk full". Templates immer direkt ins Home-Verzeichnis entpacken (siehe oben), nie über `/tmp`.

## Phase-0-Ausbau (2026-12-20, abends): Testpark, Gäste, Screenshot, Export

Neu im Projekt:

- `Scripts/Park/park_layout.gd` — Wege-Graph (12 Knoten, bidirektionale
  Kanten, BFS-Wegfindung), POIs und der Code-Aufbau der zusätzlichen
  Platzhalter-Wege (Querweg, Abzweige, Platzscheiben, Queue-Fläche mit
  Geländern), Bänke, Lampen und Bäume.
- `Scripts/Guests/guest.gd` + überarbeitetes `guest_system.gd` — 50
  Platzhalter-Gäste (Kapsel + Kopf, Farbvarianten): Spawn am Eingang,
  Zielwahl (Attraktionen/Shops/Wandern/Gehen), Bewegung auf dem Graphen,
  Warteschlange an der Achterbahn (6 Slots, Vorrücken im 3-s-Takt,
  4-s-Fahrt), Despawn am Eingang mit Nachschub.
- `Scripts/Core/quality_profiles.gd` + `Docs/DEVICE-PROFILES.md` —
  PC-Profile Mittel/Hoch/Ultra/FULL MAX und Mobile Standard/Hoch als
  konkrete Daten + Dokumentation.
- `Scripts/Tests/phase0_test.gd` — Test-Harness (nur per User-Args aktiv).

### Messlauf (headless, 4.200 Frames)

```bash
$GODOT --headless --path . -- --phase0-test --phase0-frames=4200
```

Ergebnis (Log: `~/workspace/tycoon-game/build/phase0-test-run-long.log`,
Exit-Code 0, **0 Fehler/Warnungen**):

- Gäste: Zielzahl 50 ab Frame ~300 erreicht und gehalten; über den Lauf
  **73 gespawnt, 23 regulär am Eingang verabschiedet** (Despawn + Nachschub
  funktionieren), **9 Achterbahn-Fahrten**, Warteschlange zeitweise voll (6).
- CPU-Framezeit (Wanduhr, Headless ohne GPU — reine Simulationskosten,
  **keine GPU-FPS**): Ø **6,90 ms/Frame** stabil über 4.200 Frames.
- Messmodus nutzt `Engine.time_scale=3` + Spawn-Intervall 0,05 s, damit in
  begrenzter Framezahl voller Parkbetrieb abläuft (87,1 s Spielzeit).

### Screenshot-Beleg (echt, 1920×1080)

```bash
xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . \
  --resolution 1920x1080 -- --phase0-screenshot --phase0-frames=400
```

- Ergebnis: `~/workspace/tycoon-game/build/evidence/phase00_testpark-pc_2026-12-20.png`
  (1920×1080, 583.530 Bytes) — First-Person-Blick vom Eingang über den
  Südplatz: Gäste auf den Wegen, Kiosk, Food-Stand, Station und Riesenrad
  sichtbar.
- **Ehrliche Einschränkungen:** Vulkan steht unter diesem Xvfb nicht zur
  Verfügung (`VK_KHR_surface` fehlt) — Godot fällt auf **OpenGL 3 /
  Compatibility-Renderer** mit llvmpipe-Software-Rendering zurück
  (~1,9 FPS im Lauf). Der Screenshot belegt Szene, Layout und Gäste echt,
  aber **nicht** den Forward+-Look; die Belichtung wirkt im
  Compatibility-Pfad deutlich heller/ausgewaschener als in Forward+.
  Ein Forward+-Screenshot braucht eine echte GPU bzw. den Nutzer-PC.

### Phase-0-Export

```bash
$GODOT --headless --path . --export-release "Windows Desktop" \
  ~/workspace/tycoon-game/builds/PARKWERK-Phase0.exe
```

- `PARKWERK-Phase0.exe` — 104.544.768 Bytes (PE32+ x86-64 verifiziert)
- `PARKWERK-Phase0.pck` — 49.859.108 Bytes. Der Zuwachs gegenüber dem
  ersten Export (30 KB) kommt aus dem parallel angelegten `Assets/`-Ordner
  (~67 MB Quellen: ambientCG-Texturen, Poly-Haven-Modelle, Ambience-Audio —
  siehe `ASSET_SOURCES.md`), der im Export mitgepackt wird, aber noch
  nicht in der Testszene verdrahtet ist.

### Backup

Wiederherstellbarer Projektstand nach dieser Sitzung:
`~/workspace/tycoon-game/backups/parkwerk_phase0_2026-12-20.zip`
(68.549.495 Bytes, ohne `.godot/`-Cache).

## Noch offen (bewusst spätere Schritte)

- **Android-Export / Mobile-Testbuild:** braucht Android SDK + JDK +
  Keystore — wird beim Mobile-Profil eingerichtet. Damit fehlen für das
  formale GDD-Phase-0-Kriterium noch: Mobile-Testbuild + Mobile-Screenshot
  + 30-FPS-Nachweis auf einem Gerät. Auf dieser VM nicht machbar.
- **iOS-Export (IPA):** braucht macOS/Xcode — späterer Schritt auf einem Mac bzw. CI.
- **Forward+-Screenshot** in 1920×1080: braucht echte GPU (siehe oben).
- **Echtes Gerät:** Windows-Build bisher nur erzeugt, nicht auf einem Windows-PC gestartet.

## iOS-Vorbereitung + Mobile-Steuerung (2026-12-20, nachts)

- **iOS-Export-Preset** in `export_presets.cfg` angelegt (Preset "iOS"):
  Bundle-ID `dev.parkwerk.app`, Min-iOS 15.0, `application/export_project_only=true`
  (Export erzeugt nur das Xcode-Projekt; der eigentliche Build laeuft per
  xcodebuild). `application/app_store_team_id="0000000000"` ist ein
  PLATZHALTER - Godot 4.8 verweigert den iOS-Export ohne Team-ID; fuer den
  unsignierten CI-Build ist der Wert egal, fuer eine echte Signierung muss
  Joels echte Team-ID rein.
- **Lokaler Export-Beweis (Linux):** `godot --headless --export-release "iOS" ../builds/ios/PARKWERK`
  -> Exit 0, Xcode-Projekt erzeugt (`builds/ios/PARKWERK.xcodeproj`,
  `PARKWERK.pck` 166 MB). Im erzeugten `PARKWERK-Info.plist` verifiziert:
  Bundle-ID `dev.parkwerk.app`, Orientations nur LandscapeLeft/Right,
  Scheme `PARKWERK`. Einzige Warnung: ".ipa can only be built on macOS" (erwartet).
- **Orientation-Fix in `project.godot`:** `window/handheld/orientation` stand
  auf 1 (= Portrait) und wurde auf 4 (= Sensor Landscape) korrigiert -
  Vorgabe ist durchgehend 16:9 Querformat (siehe PROGRESS.md).
- **Mobile-Steuerung** als eigene Schicht gebaut: `Scripts/Mobile/mobile_controls.gd`
  + `Scenes/Mobile/MobileControls.tscn`, als Kind-Knoten in `Scenes/Parkwerk.tscn`
  eingehangen (CanvasLayer 5). Virtueller Joystick (links), Blick per
  Wisch-Drag (rechte/freie Flaeche), grosser Interact-Button, Sprung/Sprint,
  Bauen/Tablet/Pause sowie Platzieren/Drehen im Bau-Modus (synthetischer
  Center-Klick). Aktiviert sich nur bei Touchscreen/iOS/Android oder
  Start-Argument `--mobile-controls`; PC-Steuerung unveraendert.
- **Mobile-Test:** `godot --headless "res://Scenes/Mobile/MobileControlsTest.tscn" -- --mobile-controls`
  -> 9/9 Pruefungen PASS, Exit 0 (Joystick-Vektor, Look-Rotation,
  Interact-Event in `_unhandled_input`).
- **CI-Route (GitHub Actions, macos-15):** `.github/workflows/ios-build.yml` +
  `tools/ci/fetch_assets.sh` liegen im Projekt bereit (Godot laden, Assets
  von ambientCG/Poly Haven nachladen, Export, xcodebuild unsigniert,
  IPA + IPA-INFO.txt auf Orphan-Branch `builds`).
  **Blocker:** Repo-Erstellung auf `fortnitejoelmi-max` schlaegt per
  Connector fehl (403 "Resource not accessible by integration" - wie schon
  bei beta-drop). Das leere, oeffentliche Repo `parkwerk` muss einmalig im
  Browser angelegt werden; danach laeuft der Rest (Snapshot-Push per
  `github push-files`, Workflow, IPA-Download) von hier.
