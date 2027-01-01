"""python3 tools/mosaico.py saida.jpg colunas largura arquivo..."""
import sys
from PIL import Image
o, c, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); fs = sys.argv[4:]
ims = [Image.open(f).convert("RGB") for f in fs]; h = w * ims[0].height // ims[0].width
S = Image.new("RGB", (w * c, h * -(-len(ims) // c)))
for i, m in enumerate(ims): S.paste(m.resize((w, h), Image.LANCZOS), (w * (i % c), h * (i // c)))
S.save(o, quality=88)
