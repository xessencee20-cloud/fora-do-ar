# ESTADO: Fora do Ar

Leia este arquivo primeiro ao continuar num chat novo. 1º de janeiro de 2027.

**Publicado: 0.4.0** (`main` e branch `updates`). Regra do dono: **toda atualização vai para o GitHub na hora**, código e atualização do jogo instalado, sem perguntar de novo.

O dono aprovou skins, jogabilidade e gráficos da 0.3.0. Reprovou a 1ª versão da Luz Vermelha (ida e volta no Estúdio 7) e o volume do som; os dois foram refeitos na 0.4.0.

## Onde estamos

| Etapa | Situação |
|---|---|
| 1. Conferir | pronta |
| 2. Boneco jogável (cenário cinza) | pronta nos testes automáticos; **falta o dono jogar e aprovar a sensação** |
| 3. Online com atraso simulado | não começou |
| 4. Visual final | **em andamento**: Estúdio 7 e bonecos aprovados; Luz Vermelha refeita no campo grande, esperando o dono jogar |
| 5. Partida inteira | não começou |
| 6. Instalador | adiantado a pedido: instalador e atualização automática prontos |
| 7. Até 12 provas | não começou |

Regra do projeto: não ir para a etapa 5 com a 2 ruim.

## O que já funciona

- Andar, correr, pular (segurar pula mais alto), agachar, empurrar, agarrar, carregar, arremessar, se soltar, cair, boneco mole e levantar, com os 7 personagens.
- Empurrão: recuo de 0,12 s, golpe de 0,10 s, recarga de 0,95 s. Parado desequilibra; correndo, no ar ou em quem já está desequilibrado, derruba. Agachar segura o tranco.
- Essency: mesmas regras e mesma área de colisão (nada em `Jogador.gd` pergunta quem é o personagem). No lugar do pulo, jato. Derrubado, a cadeira gira no ar e se endireita sozinha.
- Câmera que não atravessa parede, tremida leve, teclado e mouse, controle.
- Sons e efeitos feitos por cálculo.

## Gráficos (prioridade atual do dono: cenários e bonecos perto de um jogo AA; online fica para depois)

- **Bonecos** (`assets/bonecos`, refeitos por `tools/bonecos/`): a pintura original era uma foto de frente e outra de costas, com as laterais esticadas. Agora têm cabelo lateral de verdade, contorno em degradê, orelha de pele, textura única de 2048, relevo, aspereza, metal, sombra de contato e 8 níveis de detalhe. As rodas da cadeira giram.
- **Estúdio 7** (`scripts/mundo/Estudio.gd`, cena inicial): palco, paredão de TVs em que o apresentador-máquina aparece como um olho gigante que segue o jogador, letreiro de lâmpadas, câmera que vigia, sala de mentira, arquibancada, canhões de luz, neblina volumétrica.
- **Peças** feitas no Blender por código (`tools/cenario/modelos.py`) e **materiais** calculados (`tools/cenario/materiais.py`). `Materiais.gd` liga nome do material a textura, cor e desgaste. Peça nova: uma função em `modelos.py` e uma linha em `Estudio.gd`.
- **Qualidade:** F1 Baixo, F2 Médio, F3 Alto (`Qualidade.gd`; teclado do dono é um AULA F75, Fn+W se o F3 trocar de janela), escolha guardada.
- `scenes/Arena.tscn` continua sendo o cenário cinza dos testes.

## Acabamento

`Visual.novo` liga e desliga tudo isto na mesma partida (tecla **V**); os testes provam que a partida sai idêntica dos dois jeitos.

- **Cabelo** (`Cabelo.gd`, `shaders/cabelo.gdshader`, `shaders/balanco.gdshaderinc`): mechas 3D originais por boneco, geradas por `tools/bonecos/cabelo.py` sobre o couro pintado. 8 molas por boneco (4 lados × meio e ponta), raiz com peso zero. Em Juju e Nynxy a base pintada balança junto (peso na cor do vértice).
- **Rosto** (`Rosto.gd`, `shaders/boneco.gdshader`): a pintura é deformada no lugar (olhar, sobrancelha, sorriso, lábio) e a pálpebra é desenhada. Medidas em `<nome>_rosto.json`, por `tools/bonecos/medir_rosto.py`. Não há segundo olho sobreposto.
- **Corpo** (`Corpo.gd`, `Mola.gd`): molas de inclinação, amasso e cabeça; freada, erro, sacudida ao levantar, achatamento na direção da pancada, jeito próprio de cada um (`ESTILO`, `JEITO`: escolhas de animação, trocar se não combinar com a pessoa). A cadeira é rígida: quem amassa é o tronco.
- **Efeitos**: estrela curta no acerto; erro com dois riscos de ar; poeira da freada; TVzinhas girando em quem está tonto; câmera leva um empurrãozinho.
- **Apresentador** (`Apresentador.gd`): vigia, espia, ri, susto, bravo, tédio, dorme; `avisar()` é da prova e corta qualquer reação.
- **Estúdio**: piso pintado e meio brilhante, selo e setas gastas, confete velho, letreiro APLAUSOS que acende quando ele ri. A câmera do palco foi 3,3 m para o lado porque tapava a pupila.

## Luz Vermelha (`scripts/provas/`)

Pedido do dono: "igual à do Round 6", com um velho gordo barbudo gigante no lugar da boneca, em linha reta, cenário maior. Nada da série foi copiado: boneco, voz, melodia, campo e castigo são nossos.

- **Regra** (`RegraLuz.gd`): 90 m, uma travessia. O Vovô canta "batatinha frita, um, dois, três" de costas (1,7 a 4 s, compasso muda), vira em 0,70 s e olha de 2 a 3,6 s. Mexeu no vermelho, está fora. 90 s no total; quem não cruzou sai. Empurrar só enquanto ele canta; agarrar desligado.
- Infração se mede pelo **comando** (direção por 67 ms ou pulo/jato novo), nunca pela posição: ser empurrado, escorregar ou cair não elimina. Da virada até valer são 0,89 s.
- **Saída sem sangue:** chinelo gigante, tombo, confete e cantinho do castigo. Quem sai assiste ao líder; R recomeça a qualquer hora.
- **Vovô** (`Gigante.gd`, `tools/cenario/gigante.py`, `shaders/gigante.gdshader`): esculpido por código, uns 22 m, braços em dois ossos, barba com mola, olhos que acendem e encaram um por um.
- **Campo** (`LuzVermelha.gd`): galpão de 50 × 138 × 30 m com céu pintado (`pintura.gdshader`), chão (`campo.gdshader`), peças recortadas (`recorte.gdshader`), relógio, varal, bandeirinhas.
- **Voz** (`tools/fazer_voz.py`): sílabas do espeak-ng afinadas numa melodia nossa. A cantiga aparece escrita sílaba por sílaba, para quem joga sem som.
- Só robôs: partidas de 34 a 49 s, cerca de 2 em cada 3 chegam. Tecla **P** no modo livre entra e sai; TAB troca de boneco antes da largada.

## Som (`Sons.gd`)

Três canais (Efeitos, Avisos, Ambiente), compressor, limitador em −3 dB, no máximo dois sons iguais juntos, entrada macia de 1,2 s. Teclas **−** e **+** mudam o volume, **M** silencia; fica guardado. Medir: `tests/Volume.tscn` e `tools/medir_som.py`. Antes: pico +5,4 dB com 2.019 amostras estouradas. Agora: pico −9 dB, nenhuma.

## Decisões

- **Tema:** Fora do Ar (nome provisório).
- **Godot 4.7.2.** A 4.8 saiu em 10/12/2026 e ainda não tem versão de correção; trocar quando sair a 4.8.1.
- **Quem manda:** `Jogador.simular(comando, tempo)` roda no PC de quem abriu a sala. O amigo manda só o `Comando` (3 bytes). `Corpo.gd`, `BonecoMole.gd` e `Efeitos.gd` são só desenho e som.
- **Boneco mole:** a posição oficial é uma cápsula simples; os membros são física local de cada PC, só visual. Não precisa viajar pela rede.
- **Rede (etapa 3):** WebRTC direto, com `webrtc-native` oficial. Servidor só para o encontro por código; o Render serve para isso, não para o jogo. ENet para rede local e Radmin. Steam fica para depois. Para quem não conseguir ligação direta é preciso um repassador (TURN): avaliar o da Cloudflare, que exige conta do dono.
- **3 primeiras provas:** Luz Vermelha do Estúdio, Chão de Letreiro, Cenário Caindo.
- **Máscara de Neblina** ficou parecida demais com uma prova do UNFIT (respirador a menos que jogadores). Trocar por um ventilador portátil que se rouba: quem segura tem ar em volta.
- **Duelo final:** sem armas. Empurrão num palco que encolhe.
- Todo cenário com rampa; vão baixo de no mínimo 1,30 m.

## Instalador e atualização automática

- Repositório: `xessencee20-cloud/fora-do-ar`. Criado privado (daqui só dá para criar assim). **A atualização automática só funciona com ele público**, porque o jogo baixa sem senha.
- O atalho abre `Atualizador.exe` (Go, `tools/atualizador/`): lê `lista.json` da branch `updates`, baixa só o que mudou, confere o SHA-256, troca tudo de uma vez e abre o jogo. Sem internet, abre a versão instalada.
- A branch `updates` tem sempre um commit só, com a última versão.
- Para lançar versão nova: subir `config/version` no `project.godot`, rodar `installer/montar.sh` e `installer/publicar.sh`. O instalador vai junto, no link fixo `https://github.com/xessencee20-cloud/fora-do-ar/raw/updates/ForaDoAr_Instalador.exe`.
- Diferente do Show do Buiu, a atualização troca o `.pck` inteiro em vez de carregar um remendo por cima: o remendo não alcança o que já foi carregado na abertura.

## O que não foi testado

- **Médio no PC do dono, versão 0.3.0: 257 QPS; Alto: 168 QPS** (fotos dele). A 0.4.0 ainda não rodou em placa de vídeo nenhuma. O campo novo desenha 0,9 a 2,8 milhões de triângulos, menos que o Estúdio 7 no médio. GTX 1060 segue sem medir.

- Windows de verdade, placa de vídeo, quadros por segundo, som ouvido por gente, controle físico. Instalar, atualizar, abrir e desinstalar foram testados no Wine 9, um simulador de Windows. Lá o jogo só abre com `WINEDLLOVERRIDES=dinput8=`; o executável oficial do Godot tem o mesmo erro, então é do Wine.
- Internet: nada de rede existe ainda.
- As fotos saíram de uma máquina sem placa de vídeo, com Vulkan por software.

## Sabido e pendente

- Chapéus ainda não foram trazidos (etapa 5, lobby).
- Medir quadros por segundo na placa do dono e calibrar os três níveis. Nada disso foi medido ainda.
- A camisa do Buiu tem o escudo de um clube de verdade, que veio do modelo original. Entre amigos tudo bem; para publicar em loja, trocar.

## Armadilhas

- Do Godot 4.6 em diante, a malha dos modelos do Show do Buiu não acha o esqueleto sozinha. `Corpo.montar` liga à mão (`malha.skeleton`).

- Máquina com 2 núcleos: o Godot pode travar ao compilar shader. Os scripts de foto criam `override.cfg` com mais linhas de trabalho.
- Foto sem placa de vídeo: `FOTO_SEM_GPU=1` descomprime as texturas (`Textura.gd`); BC7 por software é lento demais.
- Não guardar máscara no alfa de textura: o importador altera a cor onde o alfa é zero.
- Textura nova precisa passar por `tools/importar.sh`, que liga compressão e mipmaps.

## Como rodar

```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://tests/Rodar.tscn     # testes
tools/fotos_estudio.sh 1 entrada palco jogo                          # fotos do estúdio (caras = apresentador)
tools/fotos_luz.sh 1 2                                               # fotos da prova em cada fase
tools/rostos.sh                                                      # folha de expressões
tools/movimento.sh novo nynxy buiu estudio 1                         # filma o trecho de teste (antigo = sem acabamento)
godot --path . res://tests/Desempenho.tscn -- 10                     # mede quadros, no PC com placa
godot --headless --path . res://tests/Custo.tscn                     # CPU gasta por boneco
# refazer cabelo: extrair.gd -> cabelo.py -> vestir.gd (tools/bonecos), depois tools/importar.sh
GODOT=godot tools/fotos.sh                                           # fotos em fotos/
installer/montar.sh && installer/publicar.sh                         # instalador e atualização
```
