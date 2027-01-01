#!/bin/bash
# Folha de expressões: tools/rostos.sh [nome...]
cd "$(dirname "$0")/.."; export FOTO_SEM_GPU=1; VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --resolution 640x640 res://tests/Rostos.tscn -- "$@" 2>&1 | grep -iE 'error|shader' | grep -v godot-cpu | head -5
