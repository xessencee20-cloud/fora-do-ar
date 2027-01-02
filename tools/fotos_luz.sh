#!/bin/bash
# Fotos da Luz Vermelha: tools/fotos_luz.sh [nível] [semente]
cd "$(dirname "$0")/.."; export FOTO_SEM_GPU=1; [ -f override.cfg ] || printf '[threading]\nworker_pool/max_threads=10\n' > override.cfg
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --resolution ${RES:-1280x720} res://tests/FotosLuz.tscn -- "$@" 2>&1 | grep --line-buffered -iE '^foto|SCRIPT|shader|error|at: .*gd' | head -40
