# ESTADO: Fora do Ar

Leia este arquivo primeiro ao continuar num chat novo. Versão 0.2.0, 1º de janeiro de 2027.

## Onde estamos

| Etapa | Situação |
|---|---|
| 1. Conferir | pronta |
| 2. Boneco jogável (cenário cinza) | pronta nos testes automáticos; **falta o dono jogar e aprovar a sensação** |
| 3. Online com atraso simulado | não começou |
| 4. Uma prova com visual final | não começou |
| 5 a 7 | não começaram |

Regra do projeto: não ir para a etapa 5 com a 2 ruim.

## O que já funciona

- Andar, correr, pular (segurar pula mais alto), agachar, empurrar, agarrar, carregar, arremessar, se soltar, cair, boneco mole e levantar, com os 7 personagens.
- Empurrão: recuo de 0,12 s, golpe de 0,10 s, recarga de 0,95 s. Parado desequilibra; correndo, no ar ou em quem já está desequilibrado, derruba. Agachar segura o tranco.
- Essency: mesmas regras e mesma área de colisão (nada em `Jogador.gd` pergunta quem é o personagem). No lugar do pulo, jato. Derrubado, a cadeira gira no ar e se endireita sozinha.
- Câmera que não atravessa parede, tremida leve, teclado e mouse, controle.
- Sons e efeitos feitos por cálculo.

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

## O que não foi testado

- Windows de verdade, placa de vídeo, quadros por segundo, som ouvido por gente, controle físico.
- Internet: nada de rede existe ainda.
- As fotos saíram de uma máquina sem placa de vídeo, com Vulkan por software.

## Sabido e pendente

- A textura na lateral e no alto da cabeça dos bonecos é borrada de perto. Vem dos modelos originais. Resolver na etapa 4.
- As rodas da cadeira não giram: modelo e cadeira são uma malha só. Separar na etapa 4.
- Chapéus ainda não foram trazidos (etapa 5, lobby).
- Falta escolher Baixo, Médio e Alto (etapa 4).

## Armadilhas

- Do Godot 4.6 em diante, a malha dos modelos do Show do Buiu não acha o esqueleto sozinha. `Corpo.montar` liga à mão (`malha.skeleton`).

## Como rodar

```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://tests/Rodar.tscn     # testes
GODOT=godot tools/fotos.sh                                           # fotos em fotos/
godot --headless --path . --export-release "Windows" build/win64/ForaDoAr.exe
```
