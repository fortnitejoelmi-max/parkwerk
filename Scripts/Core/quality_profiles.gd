class_name ParkwerkQualityProfiles
extends RefCounted
## Device Profiles (Phase 0) als konkrete Daten im Projekt.
##
## Die Werte sind die Ziel-Einstellungen je Profil; die Dokumentation mit
## den zugehoerigen Godot-Projekt-Keys steht in Docs/DEVICE-PROFILES.md.
## Das Anwenden zur Laufzeit (Settings-System) kommt mit Phase 1/3;
## Phase 0 verankert die Profile als Datenbasis und Pruef-Referenz.
## PC-Referenz: Preset "Hoch" (RTX 4060, 60 FPS, 300 Gaeste).

const PROFILES: Dictionary = {
	"pc_mittel": {
		"label": "PC Mittel",
		"renderer": "forward_plus",
		"shadow_atlas_size": 2048,
		"directional_shadow_mode": "orthogonal",
		"sdfgi": false,
		"ssao": false,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": false,
		"glow": true,
		"msaa_3d": 0,
		"scaling_mode": "bilinear",
		"guest_cap": 150,
		"deco_density": 0.6,
		"view_distance_m": 250,
	},
	"pc_hoch": {
		"label": "PC Hoch (Referenz RTX 4060)",
		"renderer": "forward_plus",
		"shadow_atlas_size": 4096,
		"directional_shadow_mode": "parallel_4_splits",
		"sdfgi": true,
		"sdfgi_cascades": 4,
		"ssao": true,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": true,
		"glow": true,
		"msaa_3d": 2,
		"scaling_mode": "fsr2",
		"guest_cap": 300,
		"deco_density": 1.0,
		"view_distance_m": 400,
	},
	"pc_ultra": {
		"label": "PC Ultra",
		"renderer": "forward_plus",
		"shadow_atlas_size": 8192,
		"directional_shadow_mode": "parallel_4_splits",
		"sdfgi": true,
		"sdfgi_cascades": 6,
		"ssao": true,
		"ssil": true,
		"ssr": true,
		"volumetric_fog": true,
		"glow": true,
		"msaa_3d": 4,
		"scaling_mode": "fsr2",
		"guest_cap": 450,
		"deco_density": 1.0,
		"view_distance_m": 700,
	},
	"pc_full_max": {
		"label": "PC FULL MAX",
		"renderer": "forward_plus",
		"shadow_atlas_size": 8192,
		"directional_shadow_mode": "parallel_4_splits",
		"sdfgi": true,
		"sdfgi_cascades": 8,
		"ssao": true,
		"ssil": true,
		"ssr": true,
		"volumetric_fog": true,
		"glow": true,
		"msaa_3d": 4,
		"scaling_mode": "native",
		"guest_cap": 600,
		"deco_density": 1.0,
		"view_distance_m": 1000,
	},
	"mobile_standard": {
		"label": "Mobile Standard",
		"renderer": "gl_compatibility",
		"shadow_atlas_size": 1024,
		"directional_shadow_mode": "orthogonal",
		"sdfgi": false,
		"ssao": false,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": false,
		"glow": false,
		"msaa_3d": 0,
		"scaling_mode": "bilinear",
		"guest_cap": 100,
		"deco_density": 0.5,
		"view_distance_m": 150,
		"target_fps": 30,
	},
	"mobile_hoch": {
		"label": "Mobile Hoch",
		"renderer": "gl_compatibility",
		"shadow_atlas_size": 2048,
		"directional_shadow_mode": "orthogonal",
		"sdfgi": false,
		"ssao": false,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": false,
		"glow": true,
		"msaa_3d": 2,
		"scaling_mode": "fsr",
		"guest_cap": 150,
		"deco_density": 0.75,
		"view_distance_m": 220,
		"target_fps": 30,
	},
}


static func get_profile(profile_id: String) -> Dictionary:
	return PROFILES.get(profile_id, {})


static func get_guest_cap(profile_id: String) -> int:
	var p: Dictionary = PROFILES.get(profile_id, {})
	return int(p.get("guest_cap", 100))
