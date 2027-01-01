---
name: fda-animacao
description: Adapta cabelo, rosto, roupa, jato e movimento secundário aos modelos reais de Fora do Ar. Inclui uma mola de referência.
disable-model-invocation: true
---

Pedido da sessão

$ARGUMENTS

Leia o pedido e as instruções locais. O relatório de 01/01/2027 é uma referência. Confira a versão real, os nós, testes e recursos da cópia de Fora do Ar antes de sugerir caminhos ou editar. Se o pedido for análise, mantenha somente leitura. Se for implementação, faça alterações locais pequenas e verificáveis, preservando as edições do usuário. Não altere o Show do Buiu 3D, rede, instalador, atualizador, versão ou publicação. Não publique, compre ou instale dependências. Preserve o humor sem violência gráfica, a acessibilidade de Essency e a paridade competitiva. Não atribua resultados a testes que não executou. Responda em português brasileiro.

# Movimento secundário
Mapeie a pose visual depois de Corpo, a passagem para BonecoMole e o retorno. Não escreva simultaneamente em canais controlados pelo animador e pela física. Se houver rig, confira pesos. Para malha gerada, localize o ponto em que a cabeça é construída. Teste numa instância separada.

## Cabelo
- Cabelo apenas pintado não tem pontas independentes. Preserve a raiz pintada e crie, quando autorizado, dois ou três pequenos volumes originais com contorno coerente, encaixados na coroa ou na franja. Mova só as pontas. Se não der para separar sem estragar a identidade, escolha outro personagem como piloto e detalhe a necessidade de máscara, malha ou pesos.
- Peças independentes podem usar pivôs na raiz da mecha. O arquivo exemplos/mola.gd.txt desta skill é uma referência GDScript para tufos com eixo local +Y e frente +Z. Adapte orientação, escala e nomes antes de copiar para um arquivo .gd normal do projeto. Não crie uma dependência de .claude em tempo de execução. Não faça uma cópia do script por personagem.
- Com cadeia de ossos apropriada, avalie SpringBoneSimulator3D na versão instalada. Simule a partir da mecha, nunca da raiz da cabeça. Use colisores do crânio e ombros se necessário. A mola de referência não tem colisão. Para vértices com máscara confiável pode ser melhor um shader com peso zero na raiz. Não combine três métodos sobre a mesma peça.

## Direção de animação
1. Arrancada deixa a ponta para trás. Freada faz a ponta avançar, ultrapassar levemente o repouso e estabilizar. Ao aterrar, uma oscilação maior e outra menor. Sem vento ou comando, a mecha descansa. Comece com 10° a 22° de limite e aumente só se a câmera pedir. Esses valores são para experimentar.
2. Experimente antecipação do olhar, piscar breve no contato e recuperação facial. Se não houver olhos separados, priorize inclinação do tronco ou pose de cabeça. Nunca anime olhos sobre uma fotografia que já mostre outros olhos. Separe os instantes de piscar com um gerador visual independente do sorteio de provas.
3. Na aterrissagem tente compressão visual de 5 a 9% por cerca de 80 ms, ancorada no contato com o chão. O jato de Essency pode usar desaceleração visual da roupa e um sopro curto. Não amasse a estrutura rígida da cadeira. Mantenha todos os tempos de controle existentes.
4. Atualize uma vez após a pose. Ao trocar de personagem, reaparecer, teletransportar, sair do boneco mole ou reativar um nível de detalhe, zere o histórico da mola. Se a cabeça tiver escala deformada, mantenha o pivô em referencial estável. Compare 30/60/120 FPS com o mesmo percurso. Observe os sete juntos por pelo menos dois ciclos, sem trepidação em repouso, deslocamento de raiz nem mecha atravessando os olhos.
