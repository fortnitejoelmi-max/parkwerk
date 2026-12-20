# DEVICE PROFILES – PARKWERK (Godot 4.8)

Stand: 2026-12-20 · Phase 0 · Verbindliche Profil-Definitionen laut GDD Abschnitt 7 / Phase 0

Die Profile liegen als Daten im Projekt: `Scripts/Core/quality_profiles.gd`
(`ParkwerkQualityProfiles.PROFILES`). Diese Datei dokumentiert die Werte und
ihre Godot-Entsprechungen. Das **Anwenden zur Laufzeit** (Einstellungs-Menü,
Umschalten ohne Neustart) wird mit dem Settings-System in Phase 1/3 gebaut;
Phase 0 verankert die Profile als Datenbasis und Prüf-Referenz. Aktive
Projekt-Voreinstellung ist das Referenzprofil **PC Hoch**.

Referenzformat für alle Profile: **16:9** (PC 1920×1080 Vollbild, Mobile
1920×1080 Querformat adaptiv 16:9–20:9). 21:9/4:3 bleiben per Safe Areas
funktionsfähig, sind aber kein Design-Ziel (GDD Abschnitt 7.2).

## PC-Profile (Forward+)

| Einstellung | Mittel | Hoch (Referenz) | Ultra | FULL MAX |
|---|---|---|---|---|
| Renderer | Forward+ | Forward+ | Forward+ | Forward+ |
| Schatten-Atlas (`rendering/lights_and_shadows/positional_shadow/atlas_size`) | 2048 | 4096 | 8192 | 8192 |
| direktionale Schatten | Orthogonal | Parallel 4 Splits | Parallel 4 Splits | Parallel 4 Splits |
| SDFGI (globale Beleuchtung) | aus | an, 4 Cascades | an, 6 Cascades | an, 8 Cascades |
| SSAO | aus | an | an | an |
| SSIL | aus | aus | an | an |
| SSR (Reflexionen) | aus | aus | an | an |
| Volumetrischer Nebel | aus | an | an | an |
| Glow | an | an | an | an |
| MSAA 3D | aus | 2× | 4× | 4× |
| Upscaling | Bilinear | FSR2 | FSR2 | nativ |
| Gäste-Cap | 150 | **300** | 450 | **600** |
| Deko-Dichte | 0,6 | 1,0 | 1,0 | 1,0 |
| Sichtweite (Kamera-Far / Nebel) | 250 m | 400 m | 700 m | 1000 m |

Referenz-Gate (GDD Phase 13): Preset **Hoch** muss auf einer RTX 4060 im
Referenzpark Ø 60 FPS erreichen (1-%-Low > 45 FPS). FULL MAX ist das
bewusst leistungshungrige Maximum-Profil für High-End-Karten (im Godot-
Forward+-Pfad: maximale GI-/Schatten-/Reflexionsstufen, 600 Gäste) —
es darf High-End-Hardware fordern, ist aber nicht die Abnahme-Referenz.

## Mobile-Profile (Compatibility-Renderer)

Mobile nutzt den getrennten Compatibility-Pfad (`rendering_method.mobile=
"gl_compatibility"` in `project.godot`): keine SDFGI/SSAO/SSR, Lichtstimmung
über gebackene Lightmaps/Probes und vier feste Stimmungen (Phase 8/12).

| Einstellung | Standard | Hoch |
|---|---|---|
| Renderer | Compatibility | Compatibility |
| Schatten-Atlas | 1024 | 2048 |
| direktionale Schatten | Orthogonal | Orthogonal |
| Glow | aus | an |
| MSAA 3D | aus | 2× |
| Upscaling | Bilinear | FSR | 
| Gäste-Cap | **100** | **150** |
| Deko-Dichte | 0,5 | 0,75 |
| Sichtweite | 150 m | 220 m |
| Ziel-FPS | **30 stabil** | 30 stabil |

Performance-Budget Mobile (aus der Marktanalyse, GDD): < 600–800 Draw Calls,
≤ 1,0–1,5 Mio. Tris/Frame, Gäste-KI auf Wege-Graph mit gestaffelten Ticks,
Zonen-Streaming nach Themenbereichen, Paket < 1,5–2 GB.

## Ehrlicher Stand Phase 0

- Profile sind als konkrete Daten + diese Dokumentation im Projekt verankert.
- **Nicht** Teil von Phase 0: das Laufzeit-Umschalten der Profile und der
  FPS-Nachweis auf echter Hardware. Der Phase-0-Performance-Bericht
  (Headless-CPU-Zeiten) steht in `Docs/PIPELINE.md`; GPU-Werte können auf
  der Bau-VM (keine GPU) nicht gemessen werden und bleiben Hardware-Tests
  auf Zielgeräten vorbehalten (PC: RTX 4060; Mobile: Mittelklasse-Gerät).
- Der Mobile-Testbuild (Android) braucht Android SDK/JDK/Keystore und ist
  ein eigener späterer Schritt (siehe PIPELINE.md, „Noch offen").
