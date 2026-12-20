#!/usr/bin/env bash
# PARKWERK CI: Laedt die CC0-Assets aus ihren oeffentlichen Quellen in
# derselben Ordnerstruktur wie lokal nach (Quellen/Lizenzen: Assets/LICENSES.md).
#
# Nicht enthalten (keine stabilen Direkt-URLs verfuegbar):
# - Kenney-Pakete (Nature/City Kit, Audio) - Bezug lief ueber OpenGameArt-Spiegel
# - OpenGameArt-Ambience-Einzeldateien
# Das Spiel prueft jede Asset-Datei per ResourceLoader.exists() und faellt
# sauber auf prozedurale Fallbacks zurueck (Baum-Primitive, Farbmaterialien,
# synthetisierte Sounds) - der CI-Build bleibt also voll lauffaehig, nur
# Baeume/Sounds kommen dann aus dem Fallback statt aus den CC0-Paketen.
set -u
cd "$(dirname "$0")/../.."
mkdir -p Assets/Textures/ambientCG Assets/Textures/PolyHaven Assets/Models/PolyHaven

# --- ambientCG (CC0): 7 PBR-Sets als ZIP ---
for id in PavingStones131 Asphalt019 Grass001 WoodFloor051 MetalPlates013 Tiles107 Concrete034; do
  if [ ! -d "Assets/Textures/ambientCG/$id" ]; then
    echo "ambientCG: $id"
    curl -sL --fail "https://ambientcg.com/get?file=${id}_1K-JPG.zip" -o "/tmp/${id}.zip" \
      && unzip -q -o "/tmp/${id}.zip" -d Assets/Textures/ambientCG/ \
      || echo "WARNUNG: ambientCG $id fehlgeschlagen"
  fi
done

# --- Poly Haven Texturen (CC0): 8 Sets x 4 Maps ---
for id in square_cobblestone herringbone_pavement asphalt_01 leafy_grass wood_planks metal_plate stone_pavers clay_roof_tiles; do
  mkdir -p "Assets/Textures/PolyHaven/$id"
  for map in diff nor_gl rough arm; do
    f="${id}_${map}_1k.jpg"
    if [ ! -f "Assets/Textures/PolyHaven/$id/$f" ]; then
      curl -sL --fail "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/$id/$f" \
        -o "Assets/Textures/PolyHaven/$id/$f" \
        || echo "WARNUNG: PolyHaven-Textur $f fehlgeschlagen"
    fi
  done
done

# --- Poly Haven Modelle (CC0): 13 glTF-Modelle (1K) ueber die API ---
python3 - << 'PYEOF'
import json, os, urllib.request

models = ["painted_wooden_bench", "wooden_picnic_table", "outdoor_table_chair_set_01",
          "modular_street_seating", "street_lamp_01", "street_lamp_02", "planter_box_01",
          "potted_plant_01", "wooden_crate_01", "wine_barrel_01", "large_iron_gate",
          "modular_chainlink_fence", "rock_face_01"]
base = "Assets/Models/PolyHaven"

def walk(node, prefix=""):
    for name, val in node.items():
        if isinstance(val, dict) and "url" in val:
            yield prefix + name, val["url"]
        elif isinstance(val, dict):
            yield from walk(val, prefix + name + "/")

for mid in models:
    try:
        with urllib.request.urlopen(f"https://api.polyhaven.com/files/{mid}", timeout=60) as r:
            data = json.load(r)
    except Exception as e:
        print(f"WARNUNG: PolyHaven-API {mid}: {e}")
        continue
    for rel, url in walk(data.get("gltf", {}).get("1k", {})):
        dest = os.path.join(base, mid, rel)
        if os.path.exists(dest):
            continue
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        try:
            urllib.request.urlretrieve(url, dest)
            print(f"PolyHaven-Modell: {mid}/{rel}")
        except Exception as e:
            print(f"WARNUNG: Download {mid}/{rel}: {e}")
PYEOF

echo "Asset-Fetch fertig."
