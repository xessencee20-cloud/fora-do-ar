---
name: fda-validacao
description: Verifica regressões, compara capturas e separa testes lógicos de avaliação real de imagem, som e controle.
disable-model-invocation: true
---

Pedido da sessão

$ARGUMENTS

Leia o pedido e as instruções locais. O relatório de 01/01/2027 é uma referência. Confira a versão real, os nós, testes e recursos da cópia de Fora do Ar antes de sugerir caminhos ou editar. Se o pedido for análise, mantenha somente leitura. Se for implementação, faça alterações locais pequenas e verificáveis, preservando as edições do usuário. Não altere o Show do Buiu 3D, rede, instalador, atualizador, versão ou publicação. Não publique, compre ou instale dependências. Preserve o humor sem violência gráfica, a acessibilidade de Essency e a paridade competitiva. Não atribua resultados a testes que não executou. Responda em português brasileiro.

# Critérios de aceite
- Encontre o procedimento real em tests/, tools/ e FERRAMENTAS.md. Leia os comandos antes de executá-los. Registre os testes antes/depois, seus nomes, códigos de saída e diferenças. Preserve falhas antigas no diagnóstico. Não remova ou enfraqueça testes para aprovar uma mudança.
- Compare um personagem parado, corrida com freada, pulo/jato, agachamento, empurrão no vazio e no acerto, agarrar, carregar, arremessar, cair mole e levantar duas vezes. Cubra pausa, respawn, interrupção da animação e troca de qualidade durante movimento.
- Grave ou capture o mesmo tempo e a mesma câmera em cada comparação, inclusive a vista real dos sete. Procure cabelo solto, olhos duplicados, flutuação, sombra descolada, clipping, alteração da cor de outros personagens e partículas acumuladas. Faça pelo menos uma inspeção em movimento se houver renderização. Não use uma captura de editor como prova de desempenho.
- Em ambiente sem janela, separe verificações de lógica dos testes visuais e auditivos pendentes. Marque teclado, som ouvido e controle físico separadamente. Não confunda simulação de input com uma pessoa jogando.
- Se houver alteração de prova, valide os casos de ../fda-luz-vermelha/casos-luz.json contra a regra implementada. Se uma regra local divergir da proposta, explique quais casos adaptar. Reinicie duas vezes sem duplicar pontuação, temporizadores ou sinais.
- Confira o diff final, scripts sem referência, cenas que só abrem com a pasta .claude presente, arquivos temporários e alterações alheias. Não remova arquivos do usuário. Informe “passou”, “falhou” ou “não testado” por item, com evidência e como reproduzir. Dê um único próximo teste humano que desbloqueie a decisão mais relevante.
