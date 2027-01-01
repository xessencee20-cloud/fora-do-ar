#!/bin/bash
# Importa e garante compressão e mipmaps nas texturas 3D. GODOT=... tools/importar.sh
cd "$(dirname "$0")/.."; G=${GODOT:-godot}
timeout 500 "$G" --headless --path . --import 2>&1 | grep -iE 'script error|^error'
for f in assets/bonecos/*.import assets/materiais/*.import; do
  [ -f "$f" ] || continue
  sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^compress\/high_quality=.*/compress\/high_quality=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f"
  case "$f" in
    assets/bonecos/*_relevo*) sed -i 's/^process\/size_limit=.*/process\/size_limit=1536/' "$f";;
    assets/bonecos/*_orm*) sed -i 's/^process\/size_limit=.*/process\/size_limit=1024/; s/^compress\/high_quality=.*/compress\/high_quality=false/' "$f";;
    *_orm*|*sujeira*) sed -i 's/^compress\/high_quality=.*/compress\/high_quality=false/' "$f";;
  esac
  case "$f" in *_relevo*) sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/; s/^compress\/high_quality=.*/compress\/high_quality=false/' "$f";; esac
done
timeout 500 "$G" --headless --path . --import 2>&1 | grep -iE 'script error|^error'; exit 0
