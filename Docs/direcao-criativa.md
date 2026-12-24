# Direção criativa · histórico do projeto

> Direção vigente: [nova fantasia anime 3D](ArtDirection/nova-direcao.md). O usuário rejeitou a temática visual anterior. As etapas abaixo documentam o histórico e não aprovam os modelos antigos como destino final.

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

## Etapa 3 · Proporções alongadas

Decisão confirmada pelo usuário: corpos mais alongados como na referência de Summoners War Chronicles, com fantasia estilizada em 3D. A proporção chibi de Party.png deixa de ser o alvo corporal. A referência orienta proporções, sem reproduzir seus personagens.

Versão 0.22.0 aplica uma primeira adaptação dos modelos existentes, compartilhada entre seleção e exploração. Cabeça e seus acessórios menores, tronco e membros alongados, ombros e quadris estreitados. As peças e os pontos de articulação são ajustados separadamente ao instanciar o modelo; o rig mantém escala unitária para as animações. A postura de repouso do Warrior foi refeita para os braços alongados. A câmera de exploração acompanha uma região mais alta do corpo.

Esta entrega verifica a nova silhueta em jogo. Roupas, rostos e texturas ainda são os atuais, e Support segue usando o modelo do Magician provisoriamente. Não representa uma remodelagem artística final igual à qualidade da referência. A transformação não acrescenta malhas, materiais ou texturas. FPS/térmica no aparelho do usuário ainda não foram medidos nesta versão.

Próxima decisão: aparência própria ou identidade visual compartilhada entre os cinco caminhos.

## Origem dos protagonistas · 0.23.0

Os dois moradores começam sem classe, poderes ou equipamento de combate. A escolha acontece antes do ataque. A cena da lenha ou das maçãs e o resgate de uma criança são propostas de roteiro desta versão. A primeira magia surge depois do ataque e precede a escolha de caminho.

O jogo guarda a identidade como preferência local da instalação. Trocar o protagonista mantém os perfis de progressão por classe. O retrato, a legenda inicial e as cinco ilustrações de classe refletem a escolha. A exploração ainda usa os modelos 3D legados por classe. A rotina e o resgate são narrados no prólogo ilustrado.

## Veyr e os quatro generais · 0.25.0

As referências orientam a hierarquia e o clima do ataque. Criar desenhos próprios para os cinco antagonistas. O diapasão de bronze liga o grupo ao sino de Freixo. Os nomes e as ações abaixo são propostas de roteiro.

| Personagem | Papel no ataque |
|---|---|
| Veyr | O regente de gola de tubos de bronze comanda o cerco e arranca o sino |
| Brasa | O pangolim de escamas vulcânicas rompe a paliçada |
| Sir Oren | O cavaleiro da máscara de coruja quebra a ponte com um martelo |
| Mael | A alquimista incendeia os telhados com frascos suspensos |
| Nerez | O oráculo de porcelana libera névoa e mariposas luminosas |

A [ilustração do cerco](../Content/Prologue/generais.png) aparece em três enquadramentos no prólogo de 35 segundos. Os cinco antagonistas aparecem na narrativa. Os encontros de combate ainda precisam ser desenvolvidos.

## Galeria de antagonistas · 0.26.0

A resposta foi interpretada como aprovação do visual original da versão 0.25.0. Preservar a direção atual de Veyr, Brasa, Sir Oren, Mael e Nerez.

Na escolha de classe, Antagonistas abre cinco fichas ilustradas. Voltar preserva a seleção. No teclado, G abre e fecha a galeria e as setas laterais percorrem as fichas. Os retratos reutilizam a arte do prólogo.

## A resposta do sino · 0.27.0

Decisão C — Veyr atacou Freixo para encontrar o poder escondido no protagonista. A etapa seguinte define a origem desse poder.

Proposta de roteiro — Veyr conhece a vila, mas ignora quem carrega o poder. Ao salvar a criança, o protagonista o manifesta pela primeira vez. O sino que guarda os nomes dos moradores responde ao despertar e revela o nome a Veyr. O toque é audível e a revelação é narrada por legendas. A escolha de classe ocorre depois e vale para ambos os protagonistas.

## A divindade selada · 0.28.0

Decisão A — o poder vem de uma divindade selada dentro do protagonista. A origem é comum às duas identidades e aos cinco caminhos. O morador desconhece essa presença até o resgate.

Proposta de cena — quando o protagonista estende a mão, o ruído do desabamento cessa. Na visão, a divindade ainda dorme. Uma centelha atravessa o selo e ergue a laje. A criança escapa e só então o sino revela a Veyr quem carrega o poder. A divindade permanece presa. Seu nome, suas intenções e a autoria do selo estão em aberto.

## Duas naturezas · 0.29.0

Decisão D — a divindade tem luz e trevas. As escolhas do jogador influenciam qual delas se manifesta.

Primeira decisão implementada após o resgate. A cena espera por um toque ou pelas teclas 1 e 2. A barreira da Luz protege os sobreviventes e concede pelo menos um segundo de guarda ao usar Ruptura. A sombra das Trevas ataca a guarda e aumenta o dano base de Ruptura de 55 para 67 por alvo.

A escolha vale para todas as classes e perfis do protagonista selecionado nesta instalação. Rever o prólogo e escolher novamente substitui a afinidade ao concluir ou pular a cena seguinte. Pular antes de decidir preserva a afinidade existente ou mantém o estado neutro. A versão atual registra uma decisão. A evolução cumulativa ao longo da campanha segue em aberto.

## Protagonistas e evolução · 0.30.0

Os dois moradores usam modelos 3D na escolha e na vila. Cada um conserva rosto e cabelo nas cinco classes. Os dez GLBs gerados por Tools/avatars.py são protótipos articulados de baixa complexidade. A fidelidade às ilustrações e a fluidez em aparelhos Android ainda precisam de avaliação.

No abrigo, abra Evolução. Cada nível após o primeiro concede um ponto retroativo, até nove no nível 10. Cada ramo tem cinco talentos sequenciais. É possível combinar os ramos e redistribuir sem custo. A afinidade do prólogo é independente. O perfil de cada classe mantém a distribuição ao trocar de protagonista.

Tests/check.sh verifica os modelos e poses, ganho de ponto, ordem dos talentos, gravação, redistribuição e os efeitos de Eclipse e Alvorada. Frequências simuladas de animação não medem FPS no aparelho.
