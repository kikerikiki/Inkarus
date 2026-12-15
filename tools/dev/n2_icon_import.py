"""Lauf N2, Strang K: schreibt die .import-Dateien der Welt-Icons in einer einheitlichen Kompression.

    python -I tools/dev/n2_icon_import.py <Modus> [Ordner]

Modus (Godot 4.6.1 bietet ASTC nur als 4x4 und 8x8 an, nicht 5x5/6x6):
  astc4   VRAM, high_quality=true  (ASTC 4x4 am Handy, BPTC am PC)   = Stand N1
  astc8   VRAM, high_quality=false (ASTC 8x8 am Handy, DXT5 am PC)
  basis   Basis Universal (compress/mode=4), UASTC; Stufe/RDO über die Umgebung
          (BASIS_LEVEL, BASIS_RDO)
"""
import glob, os, sys

mode = sys.argv[1]
root = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "textures", "map", "icons")
P = {
    "astc4": dict(mode=2, hq="true", level=0, rdo="0.0", q="0.7"),
    "astc8": dict(mode=2, hq="false", level=0, rdo="0.0", q="0.7"),
    "basis": dict(mode=4, hq="true", level=int(os.environ.get("BASIS_LEVEL", "0")),
                  rdo=os.environ.get("BASIS_RDO", "0.0"), q=os.environ.get("BASIS_Q", "0.7")),
}[mode]
T = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=%d
compress/high_quality=%s
compress/lossy_quality=%s
compress/uastc_level=%d
compress/rdo_quality_loss=%s
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""
n = 0
for f in glob.glob(os.path.join(root, "**", "*.webp"), recursive=True):
    rel = os.path.relpath(f, os.path.join(root, "..", "..", "..")).replace("\\", "/")
    with open(f + ".import", "w", encoding="utf-8", newline="\n") as fh:
        fh.write(T % (rel, P["mode"], P["hq"], P["q"], P["level"], P["rdo"]))
    n += 1
print(n, ".import-Dateien,", mode)
