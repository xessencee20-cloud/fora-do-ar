---
name: fda-luz-vermelha
description: Cria ou revisa um protótipo local da Luz Vermelha no Estúdio 7 com empurrões justos e aviso acessível.
disable-model-invocation: true
---

Pedido da sessão

$ARGUMENTS

Leia o pedido e as instruções locais. O relatório de 01/01/2027 é uma referência. Confira a versão real, os nós, testes e recursos da cópia de Fora do Ar antes de sugerir caminhos ou editar. Se o pedido for análise, mantenha somente leitura. Se for implementação, faça alterações locais pequenas e verificáveis, preservando as edições do usuário. Não altere o Show do Buiu 3D, rede, instalador, atualizador, versão ou publicação. Não publique, compre ou instale dependências. Preserve o humor sem violência gráfica, a acessibilidade de Essency e a paridade competitiva. Não atribua resultados a testes que não executou. Responda em português brasileiro.

# Modo de prova opcional
Somente implemente com um pedido explícito referente à prova. Leia casos-luz.json deste diretório. Abaixo há uma proposta de design para lacunas, subordinada às decisões do usuário e às regras já estabelecidas. Não altere o modo livre nem introduza online, campeonato ou pontuação persistente.

Regra em uma frase — Avance quando o olho deixar, pare quando ele abrir e empurre os amigos antes do aviso para tirá-los da melhor posição.

## Protótipo local
1. Use uma entrada de teste que carregue o Estúdio 7 e sua movimentação existente. Encontre um percurso contínuo com largada e chegada visíveis e acessíveis ao jato. Defina progresso pelo corpo físico. Posicione os 2 a 7 participantes sem sobreposição. Se não houver modo local para sete, use entradas de teste que passam pelo mesmo caminho de comandos, identificadas como simulação.
2. Use uma máquina de estados simples com tempo de física e semente reproduzível nos testes. Preparação, VAI, ATENÇÃO, PARA e resultado. Como ponto inicial, use limite total de 90 s, avanço de 2 a 4 s, aviso de 0,9 s e fiscalização de 1 a 2 s. Ajuste após medir freada, duração de golpe e latência de sinal. Nunca encurte o aviso aleatoriamente. Se o trecho acabar em poucos segundos, avalie idas e voltas com portais visíveis antes de alongar artificialmente a espera.
3. Proposta inicial: durante VAI, permita empurrão. Na entrada de ATENÇÃO, bloqueie novos empurrões e desabilite agarre, transporte e arremesso durante toda a prova se não houver regra local para eles. Preserve o modo livre. Atores que já receberam impulso conservam o movimento físico. Não permita enfileirar golpe para o próximo VAI. Resolva mudança de fase antes do comando do mesmo tick.
4. Em PARA, verifique intenção voluntária de locomoção após a zona morta e tentativa de pulo/jato. Use a entrada antes de zerar o controle. Nunca derive infração de velocidade bruta ou posição alterada por empurrão, deslizamento sem comando, pouso, animação, jato anterior ou colisão. Aplique filtro curto e testável a ruído analógico e conte pulsos de ação deliberados. Registre motivo e tick.
5. Sugestão de penalidade: na primeira infração de cada PARA, marque “FLAGRADO” e faça retornar ao último ponto seguro validado, livre de sobreposição. Se não houver outro, use a largada segura. Não reaplique no mesmo PARA. Zere movimento visual após reposicionar. Não premie o empurrão que joga alguém sobre a chegada em PARA. Exija passagem ou confirmação em fase válida. Valide a chegada em VAI ou ATENÇÃO, uma vez por pessoa, usando o corpo e direção correta. Em caso de empate no mesmo tick, compartilhe a posição. No tempo limite, apresente concluintes e progresso válido dos demais separadamente, sem inventar vencedor se ninguém completou.
6. Faça o olho conduzir as fases usando também forma, texto e som. O aviso sempre vence outra reação. Ofereça reiniciar e voltar ao modo livre. Confira os casos da tabela, a clareza sem áudio e a igualdade competitiva. Faça resumo das hipóteses e dos ajustes disponíveis.
