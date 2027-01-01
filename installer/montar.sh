#!/bin/bash
# Monta tudo para Windows: jogo, atualizador, instalador e os arquivos da atualização.
# Precisa de godot (com o modelo de exportação do Windows), go e makensis. A versão sai do project.godot.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}; GO=${GO:-go}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
[[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "versão inválida: $V"; exit 1; }
B="$PWD/build/win64"; U="$PWD/build/updates"; rm -rf "$B" "$U"; mkdir -p "$B" "$U"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --fixed-fps 60 res://tests/Rodar.tscn | tail -1 | tee /dev/stderr | grep -q ' 0 errados' || { echo "testes do jogo falharam"; exit 1; }
(cd tools/atualizador && "$GO" test ./... && CGO_ENABLED=0 GOOS=windows GOARCH=amd64 "$GO" build -trimpath -ldflags="-s -w -H=windowsgui" -o "$B/Atualizador.exe" .)
"$GODOT" --headless --path . --export-release "Windows" "$B/ForaDoAr.exe"
printf '{"versao":"%s"}\n' "$V" > "$B/versao.json"
makensis -V2 -INPUTCHARSET UTF8 -DVERSAO="$V" -DPASTA="$B" -DSAIDA="$PWD/build/ForaDoAr_Instalador.exe" installer/ForaDoAr.nsi
python3 - "$V" "$B" "$U" <<'P'
import gzip, hashlib, json, os, sys
v, b, u = sys.argv[1:]
arq = []
for n in ("ForaDoAr.exe", "ForaDoAr.pck", "Atualizador.exe"):
    d = open(os.path.join(b, n), "rb").read(); z = gzip.compress(d, 9, mtime=0)
    assert len(z) < 95 << 20, f"{n} passou do limite do GitHub"
    nome = f"{n}-{v}.gz"; open(os.path.join(u, nome), "wb").write(z)
    arq.append({"baixar": nome, "destino": n, "sha256": hashlib.sha256(d).hexdigest(), "tamanho": len(z)})
json.dump({"versao": v, "arquivos": arq}, open(os.path.join(u, "lista.json"), "w"), indent=1)
P
ls -la "$B" "$U" build/*.exe
