"""Junta fotos numa folha só: python3 tools/folha.py prefixo saida.jpg colunas"""
import glob, sys
from PIL import Image
fs = sorted(glob.glob(f"fotos/{sys.argv[1]}*.png")); c = int(sys.argv[3])
S = Image.new("RGB", (800 * c, 450 * -(-len(fs) // c)))
for i, f in enumerate(fs):
    S.paste(Image.open(f).convert("RGB").resize((800, 450)), (800 * (i % c), 450 * (i // c)))
S.save(sys.argv[2], quality=88)
