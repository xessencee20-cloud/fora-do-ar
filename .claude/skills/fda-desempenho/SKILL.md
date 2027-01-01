---
name: fda-desempenho
description: Mede o custo da cena com sete participantes em F1, F2 e F3 e explicita o que falta validar na GTX 1060.
disable-model-invocation: true
---

Pedido da sessão

$ARGUMENTS

Leia o pedido e as instruções locais. O relatório de 01/01/2027 é uma referência. Confira a versão real, os nós, testes e recursos da cópia de Fora do Ar antes de sugerir caminhos ou editar. Se o pedido for análise, mantenha somente leitura. Se for implementação, faça alterações locais pequenas e verificáveis, preservando as edições do usuário. Não altere o Show do Buiu 3D, rede, instalador, atualizador, versão ou publicação. Não publique, compre ou instale dependências. Preserve o humor sem violência gráfica, a acessibilidade de Essency e a paridade competitiva. Não atribua resultados a testes que não executou. Responda em português brasileiro.

# Meta de referência
1080p e 60 FPS em GTX 1060. Registre modelo e VRAM quando disponíveis. Não presuma qual preset alcançará a meta. Um quadro a 60 FPS dura aproximadamente 16,67 ms. Não afirme que o jogo foi testado na GTX 1060 usando outra GPU, um servidor sem janela ou FPS simulados.

1. Descubra o que F1, F2 e F3 realmente alteram. Compare na mesma câmera, resolução de saída, escala interna, renderizador, limite de FPS e VSync. Identifique editor, execução do projeto ou build. Registre CPU, GPU, driver e memória se acessíveis.
2. Faça uma passagem inicial separada e três repetições comparáveis por preset. Sugestão de trecho de 30 s com sete atores: 10 s de corrida e inversão, 10 s com dois impactos, agarre e queda, 10 s com jato, fumaça, TVs e agrupamento. Use os meios de teste locais, sem criar o sistema de partida ou os bots finais. Se precisar, use entradas gravadas. Identifique o que foi simulado.
3. Se houver dados por quadro, calcule mediana e p95 em ms e proporção de quadros acima de 16,67 ms. Informe média real em FPS por quadros divididos pelo tempo. Com poucas leituras manuais, use observações pontuais sem inferir percentis. Examine Profiler para script e física e Visual Profiler para renderização se disponível. Não some tempos de CPU e GPU sobrepostos.
4. Mude uma variável por vez. Investigue sombras, neblina volumétrica, renderizações redundantes de telas, materiais instanciados, partículas sobrepostas, geometria repetida e criação de objetos por quadro. Verifique se o ganho aparece nas medições e se a silhueta continua boa. Não sacrifique a leitura dos avisos, dos limites ou do empurrão no F1.
5. Se faltar GPU, forneça instruções de teste e uma tabela vazia identificada como pendente. Não invente economia. Para Windows, não atualize o binário distribuído. Use somente os recursos de teste do projeto ou uma execução local autorizada.
