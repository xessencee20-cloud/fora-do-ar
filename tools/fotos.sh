#!/bin/bash
# Fotos do jogo numa máquina sem placa de vídeo (Vulkan por software). GODOT=caminho tools/fotos.sh [cena...]
cd "$(dirname "$0")/.."
export FOTO_SEM_GPU=1
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json} xvfb-run -a -s "-screen 0 1600x900x24" \
  "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 res://tests/Fotos.tscn -- "$@"
