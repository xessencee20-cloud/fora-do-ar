#!/bin/bash
# Publica a atualização que montar.sh deixou em build/updates. Quem já tem o jogo recebe ao abrir.
# O instalador vai junto: https://github.com/xessencee20-cloud/fora-do-ar/raw/updates/ForaDoAr_Instalador.exe
# A branch "updates" guarda só a última versão, para o repositório não inchar.
set -euo pipefail
cd "$(dirname "$0")/.."
V=$(python3 -c 'import json;print(json.load(open("build/updates/lista.json"))["versao"])')
URL=$(git remote get-url origin); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp build/updates/* build/ForaDoAr_Instalador.exe "$T"; cd "$T"; git init -q -b updates; git add -A
git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit -qm "Atualização $V"
git push -f "$URL" updates:updates
