#!/bin/bash
# Filma o mesmo trecho com a camada visual ligada ou desligada. DE=0 ATE=9 PASSO=2 RES=640x360 tools/movimento.sh novo buiu juju [estudio] [nível]
cd "$(dirname "$0")/.."; export FOTO_SEM_GPU=1; rm -rf "fotos/mov_$1"; [ -f override.cfg ] || printf '[threading]\nworker_pool/max_threads=10\n' > override.cfg
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --resolution ${RES:-640x360} res://tests/Movimento.tscn -- "$@" 2>&1 | grep --line-buffered -E '^quadros|SCRIPT|shader|at: .*gd' | head -20
