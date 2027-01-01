---
name: fda-direcao
description: Coordena uma melhoria visual local do Fora do Ar e, se pedida, a primeira prova. Lê os procedimentos especializados sem depender de outros pacotes.
disable-model-invocation: true
---

Pedido da sessão

$ARGUMENTS

Leia o pedido e as instruções locais. O relatório de 01/01/2027 é uma referência. Confira a versão real, os nós, testes e recursos da cópia de Fora do Ar antes de sugerir caminhos ou editar. Se o pedido for análise, mantenha somente leitura. Se for implementação, faça alterações locais pequenas e verificáveis, preservando as edições do usuário. Não altere o Show do Buiu 3D, rede, instalador, atualizador, versão ou publicação. Não publique, compre ou instale dependências. Preserve o humor sem violência gráfica, a acessibilidade de Essency e a paridade competitiva. Não atribua resultados a testes que não executou. Responda em português brasileiro.

# Direção de Fora do Ar

Use os procedimentos irmãos listados abaixo como documentação. Leia os respectivos SKILL.md pelo sistema de arquivos, sem tentar invocar comandos de barra aninhados. O pedido principal define o escopo também nos procedimentos lidos. Se faltar algum, prossiga no que for possível. A meta é tornar a ação compreensível e divertida com sete pessoas na tela.

## Modos
- Sem argumentos ou com “diagnóstico”, somente leia e entregue os três problemas mais importantes com evidências e uma recomendação por problema.
- Com “visual”, implemente o trabalho visual descrito abaixo. Preserve as regras do empurrão, os mapas e o fluxo de partida. Não implemente provas nesse modo.
- Com “prova”, leia também ../fda-luz-vermelha/SKILL.md e casos-luz.json. Implemente a primeira prova em teste local isolado se ainda faltar. Se já existir, audite e corrija os defeitos reproduzíveis dela sem duplicar sistemas. Uma solicitação explícita para fazer ambos autoriza a sequência visual e depois prova.
- Não trate uma dúvida do usuário ou um exemplo de futura prova como permissão para alterar o jogo.

## Antes de alterar
1. Confirme o repositório, estado do Git e as instruções locais. Leia ESTADO.md, FERRAMENTAS.md, CREDITOS.md, README.md, project.godot e os testes relevantes quando presentes. Anote divergências e respeite decisões atuais. Não execute instaladores ou scripts de publicação.
2. Aponte a cena de jogo real e o caminho até o Estúdio 7. Procure em scripts/jogador/ por Jogador, Corpo, BonecoMole, Comando, Controles, Camera e Robo. Em scripts/mundo/ procure Efeitos e Sons. Os nomes são pistas do README. Procure a construção procedural mesmo se a cena for quase vazia. Verifique shaders e recursos importados. Identifique onde separar visual, regras e instrumentação.
3. Registre a versão real de Godot, renderizador e comando de teste descoberto. Se disponível, rode a suíte segura antes das mudanças. O relatório dizia 66 testes na v0.3.0, não imponha essa contagem. Não abra o projeto original em versão incompatível. Se só puder ler o código, identifique verificações pendentes e avance nas alterações independentes autorizadas.
4. Leia ../fda-validacao/SKILL.md e ../fda-desempenho/SKILL.md para planejar capturas e medições comparáveis antes de editar. Não crie um segundo sistema de testes se os existentes já cobrem o necessário.

## Execução do modo visual
1. Leia ../fda-elenco/SKILL.md e ../fda-animacao/SKILL.md. Crie a comparação numa cena separada ou no recurso de teste existente. Escolha uma cabeça que permita ver movimento secundário da câmera de jogo. Faça primeiro um ciclo curto de arrancada, freada, salto ou jato, impacto, queda e retorno. Mostre a diferença ligado/desligado. Não altere a cena usada em produção antes das verificações possíveis.
2. Leia ../fda-empurrao/SKILL.md. Faça funcionar contato e reação em dois participantes, incluindo Essency nos dois papéis. Só depois aplique soluções compatíveis ao elenco. Preserve os sete e registre limites reais de cada modelo.
3. Leia ../fda-estudio/SKILL.md e ../fda-sinais/SKILL.md. Melhore os pontos da câmera que atrapalham as silhuetas, a chegada do golpe ou a leitura da plateia. Use o apresentador para reagir a um evento real. Não crie decoração sem função nem reescreva o mapa.
4. Use ../fda-paridade/SKILL.md e ../fda-validacao/SKILL.md para conferir o resultado. Evite que a amplitude de uma reação implique deslocamento do corpo físico. Termine as correções independentes mesmo se algum teste exigir hardware real.

## Fechamento
Entregue em poucas linhas o que mudou e onde testar, os arquivos tocados, comandos e resultados, pendências reais e uma pergunta de sensação ao jogador. Distinga comparação automática, observação em vídeo e julgamento humano. Não declare “qualidade AA atingida”. Não altere a distribuição nem antecipe as outras provas, o online ou o campeonato.
