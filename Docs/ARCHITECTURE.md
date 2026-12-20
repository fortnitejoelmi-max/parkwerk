# ARCHITEKTUR – PARKWERK (Godot)

Phase 0: Fundament. Das GDD (`../../GAME-CONCEPT.md`) bleibt die inhaltliche
Wahrheit; dieses Dokument beschreibt nur den technischen Aufbau im Godot-Projekt.

## Projektstruktur

```
project-godot/
  project.godot            Engine-Settings, Input Map, Renderer-Profile
  export_presets.cfg       Windows-Desktop-Preset (weitere Presets folgen)
  Scenes/
    Main.tscn              Hauptszene: Umgebung + Testpark-Platzhalter + Spieler
    Player/Player.tscn     First-Person-Charakter (Kapsel, Kopf, Kamera)
  Scripts/
    Core/game.gd           ParkwerkGame – Spielzustand, Tageszyklus (Gerüst)
    Player/player_controller.gd  ParkwerkPlayer – FP-Steuerung (fertig, Phase 0)
    Building/building_system.gd  Ghost-Platzierung, Snap, Undo (Gerüst, Phase 2)
    Guests/guest_system.gd       Gäste-KI, Archetypen, LOD (Gerüst, Phase 6)
    Economy/economy.gd           Konto, Preise, Kredite (Basis + Gerüst, Phase 3)
    Rides/ride_system.gd          Attraktionen, Wartung (Gerüst, Phase 4)
    Shops/shop_system.gd         Shops, Lager, Kassen (Gerüst, Phase 5)
    Audio/audio_system.gd        Varianten-Pools/Shuffle-Bag (Basis, Phase 11)
  Docs/                    PIPELINE.md + diese Datei
```

Alle Systeme sind als globale Klassen (`class_name Parkwerk*`) registriert und
können ohne Pfad-Importe referenziert werden.

## Hauptszene (Phase-0-Testpark)

`Main.tscn` enthält bewusst nur Platzhalter, alle mit `Placeholder_`-Präfix im
Namen und Standard-Materialien (keine finalen Assets):

- `WorldEnvironment`: prozeduraler Himmel, ACES-Tonemapping, Glow, Nebel,
  leichte Farbkorrektur — zeigt die Grafikrichtung (sonniger Tag, satte Farben).
- `Sun`: DirectionalLight3D mit Schatten.
- `Ground`: 240×240 m Bodenplatte mit Kollision.
- Platzhalter: Hauptweg, Achterbahn-Station (Box), Riesenrad (Torus),
  Food-Stand, Kiosk, Eingangsbogen, zwei Bäume.
- `Player`: startet am Eingang (Z +16) mit Blick in den Park.
- `HUD`: Fadenkreuz-Punkt + Steuerungs-Hilfszeile (16:9-Safe-Area, unten links).

## Steuerung (Input Map in project.godot)

| Aktion | Tasten | Zweck |
|---|---|---|
| `move_forward/back/left/right` | W/A/S/D + linker Stick | Laufen |
| `jump` | Space / Gamepad A | Springen |
| `sprint` | Shift | Sprinten |
| `interact` | E / Gamepad X | Kontext-Interaktion (ab Phase 1) |
| `ui_cancel` | Esc (Engine-Standard) | Maus freigeben |

Maus-Look läuft über gefangene Maus (`MOUSE_MODE_CAPTURED`), Klick fängt sie
wieder ein. Mobile-Steuerung (virtueller Joystick, Look-Drag, Kontext-Button)
kommt mit dem Mobile-Profil; die Input-Actions sind dafür bereits angelegt
(Touch-Emulation in den Projekt-Settings bewusst aus).

## Renderer-Profile

- **PC:** Forward+ — Ziel sind die GDD-Presets Mittel/Hoch/Ultra/FULL MAX
  (Skalierung wird in Phase 13 konkretisiert; in Godot über
  RenderingServer-/Environment-Parameter + 3D-Skalierung abgebildet).
- **Mobile:** Compatibility (`rendering_method.mobile="gl_compatibility"`),
  gebackene/einfache Lichtstimmung, Gäste-Caps 100–150, stabile 30 FPS vor
  Effekten (Budget aus der Mobile-Analyse im GDD).

## Format

Durchgehend **16:9**: PC Vollbild 1920×1080; Mobile Querformat 1920×1080
adaptiv bis 20:9. HUD-Elemente liegen in Safe Areas, damit 21:9/4:3 und
Notch-Geräte nichts abschneiden. (Die kurzzeitig diskutierte 9:16-Hochformat-
Variante wurde vom Nutzer am 2026-12-20 zurückgenommen und gilt nicht.)

## Nächste Schritte (Phasen laut GDD/PROGRESS)

Phase 1 vertieft den FP-Controller (Interaktion, Kisten tragen, Hotbar) und
führt den Screenshot-Beleg (1920×1080) ein; die System-Gerüste werden Phase
für Phase mit Leben gefüllt — kein System wird vor seiner Phase „fertig"
behauptet.
