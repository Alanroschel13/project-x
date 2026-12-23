# Direção criativa · A Ponte dos Nomes

## Etapa 1 · A abertura

A abertura precisa situar o jogador no mundo e dar ao herói um motivo para agir. A vila natal vive dentro de um vale florestal. A referência visual enviada destaca vegetação em vários planos, luz do dia, ruínas antigas em altura e perspectiva atmosférica. A vila deve aparecer antes e depois da sua destruição pelo antagonista principal.

### Roteiro da versão 0.20.0

- **Freixo.** Uma vila de madeira e pedra cresceu ao redor das raízes de uma árvore antiga. Seu sino guarda a memória dos nomes dos moradores.
- **A queda.** Veyr, o Rei Sem Nome, arranca o sino. As pedras da ruína cedem e soterram a vila.
- **O último toque.** O herói escapa com o badalo. Os sobreviventes fogem para a Vila dos Sinos, o abrigo inicial da campanha.

Freixo, Veyr e o badalo são escolhas narrativas iniciais desta versão. O prólogo é uma cutscene ilustrada de três planos, com duração de 23,5 segundos, legendas, opção de pular e reprodução na seleção de classe. O mapa jogável existente representa o abrigo dos sobreviventes. A reconstrução de Freixo como área explorável fica para uma etapa posterior à definição da direção visual.

## Etapa 2 · O sobrevivente escolhe seu caminho

Decisão do usuário: o protagonista já pertence a este mundo. Após o ataque à vila, segue um dos caminhos Tank, Archer, Warrior, Support ou Magician. Support substitui Assassino. Não há chegada de outro mundo. A imagem enviada de Summoners War Chronicles orienta a discussão visual, sem incorporar personagens ou equipamentos daquela obra.

Implementação 0.21.0: na primeira abertura, o prólogo precede a seleção. Após assistir ou pular, escolhe-se o caminho e entra-se no abrigo. Support ataca à distância e usa Amparo, que restaura até 35 PV e concede 2 segundos de proteção, por 15 de recurso e 6 segundos de recarga. Funciona sem inimigo selecionado. No protótipo solo afeta apenas o protagonista; cura de aliados depende de um sistema de aliados ainda inexistente. Seu salvamento usa um namespace próprio, preservando os arquivos anteriores do Assassino.

Limite visual explícito: Support usa temporariamente o modelo e retrato do Mago, com pose de conjuração e efeito verde. Não é um modelo novo aprovado. Proporções finais, roupas, rostos e armas das cinco classes ainda serão definidos com o usuário. Os demais modelos 3D são preservados nesta etapa.

Próxima decisão: proporções corporais dos personagens, comparando o chibi de Party.png com os corpos mais alongados da referência atual.
