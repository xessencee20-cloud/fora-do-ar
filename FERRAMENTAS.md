# Ferramentas

## Programas
| Nome | Versão | Licença | Para quê |
|---|---|---|---|
| [Godot](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) | 4.7.2-stable, SHA-512 conferido | MIT | motor e exportação |
| [Blender (bpy)](https://pypi.org/project/bpy/) | 5.3.1 | GPL (só a ferramenta; o que se cria é do dono) | modelar as peças |
| numpy, scipy, opencv, numba, trimesh, embreex, fonttools | do PyPI | livres | pintar e calcular materiais |
| [espeak-ng](https://github.com/espeak-ng/espeak-ng), pelo pacote [espeakng-loader](https://pypi.org/project/espeakng-loader/) | 1.52.0 / 0.2.4 | GPL 3 (só a ferramenta, fora do jogo) / MIT | falar as sílabas do Vovô |
| scikit-image | 0.26 | BSD | esculpir o Vovô |
| Go | 1.27.5 | BSD | atualizador automático |
| NSIS | 3.09 | zlib/libpng | instalador |
| Wine | 9.0 | LGPL | testar instalador e atualização fora do Windows |

## Skills (3, só texto, lidas por inteiro; nada instalado no PC do dono)
Fonte: [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills), versão `1963ef1e45628f2e7ade9acf23ef5f2cb09c0c74`, licença Apache 2.0.

| Skill | Para quê |
|---|---|
| `godot-physics` | camadas, consultas e diferenças do Jolt |
| `godot-gdscript-headless-testing` | testes automáticos sem abrir janela |
| `godot-multiplayer` | etapa 3 |

Para os gráficos, trocadas pelas de cima enquanto durar esta fase (continuam 3 por vez, lidas, sem instalar nada):

| Skill | Versão | Licença | Para quê |
|---|---|---|---|
| [`scenario-godot-rendering-lighting`](https://github.com/scenario-labs/skills) | `5711de62f1b8c8ba09985f98fd323e1239b22b39` | MIT | luz, neblina, níveis de qualidade no Godot 4.7.2 |
| [`blender-hardsurface-modeling`](https://github.com/EL4CTEO/blender-skills) | `b41afe28b202d88502666979493aaf093e3fccef` | MIT | chanfro e normais das peças |

Só os textos foram usados; nenhum script delas foi executado.

Enviadas pelo dono em 01/01/2027, lidas por inteiro (só texto, sem rede, sem script que rode), em `.claude/skills/`: `fda-direcao`, `fda-elenco`, `fda-animacao`, `fda-empurrao`, `fda-estudio`, `fda-sinais`, `fda-paridade`, `fda-desempenho`, `fda-validacao`, `fda-luz-vermelha`.
O jogo não depende dessa pasta para funcionar.

## Vistas e não usadas
- `edemaistre/godot-expert-skills`: mesmo conteúdo da de luz, mas sem licença no repositório.
- Poly Haven e ambientCG (texturas CC0): bloqueados na rede desta sessão. O dono pode liberar em Settings > Capabilities.
- Plugins da Pagespool e outros do catálogo: dependem de um serviço de fora.
- `godot-gdscript-patterns` (wshobson/agents): genérica, não acrescentava.
- Catálogo de modelos CC0 (Mint): avaliar na etapa 4.

## Previstas
- [webrtc-native](https://github.com/godotengine/webrtc-native), plugin oficial do Godot, MIT: etapa 3.
