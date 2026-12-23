# Nova direção — fantasia anime 3D

## Dois protagonistas e cinco caminhos

A direção anime foi aprovada. O jogador escolhe homem ou mulher antes do ataque. Após a destruição da vila, o sobrevivente escolhido pode seguir qualquer um dos cinco caminhos. A identidade permanece a mesma durante toda a jornada.

- [Protagonista masculino](Concepts/homem.png) com cabelo prateado curto e olhos castanho-avermelhados, inspirado no Warrior da primeira prancha.
- [Protagonista feminina](Concepts/mulher.png) com olhos verdes e cabelo castanho preso em rabo de cavalo alto, inspirada na Archer da primeira prancha.

As duas bases são propostas visuais. O rosto, a pele, o cabelo, a altura e as proporções ficam vinculados ao protagonista. Cada classe equipa traje, arma e efeitos próprios. Preservar a mesma cabeça e o mesmo corpo 3D ao testar as cinco classes. A classe define os atributos e habilidades para ambas as aparências. A prévia em [caminhos.html](caminhos.html) compara ilustrações. A implementação 3D ainda está pendente.

## Decisões do usuário

- Referência principal: personagens de Summoners War Chronicles enviados na conversa.
- Corpos alongados, fantasia estilizada em 3D, exploração livre e combate em tempo real.
- Caminhos: Tank, Archer, Warrior, Support, Magician.
- O protagonista já vive neste mundo. Sua vila florestal é atacada pelo antagonista principal, iniciando sua jornada e escolha de caminho.
- Uma pergunta de direção criativa por vez, seguida de consolidação e trabalho concreto.

A [primeira prancha](Concepts/caminhos-anime-v1.png) orienta os equipamentos. As duas pranchas atuais definem a continuidade visual.

## Proposta artística desta etapa

Fantasia anime luminosa, com silhuetas elegantes, rostos expressivos, cabelo em volumes grandes e materiais limpos. Anatomia de aproximadamente seis a sete cabeças, variando por personagem. Roupas construídas em camadas legíveis, tecidos leves, armaduras estilizadas e focos mágicos com formas próprias. A referência informa a linguagem; personagens, símbolos e equipamentos serão originais.

A vila será construída em um vale florestal de vegetação exuberante, águas claras e ruínas de pedra clara. A vida cotidiana deve ser visível antes do ataque. A destruição transforma lugares reconhecíveis e cria objetivos pessoais para o protagonista.

A temática de sinos, o nome A Ponte dos Nomes, Freixo, Veyr e a busca pelo badalo deixam de ser obrigatórios nesta proposta. Foram decisões provisórias do desenvolvimento anterior, não requisitos confirmados pelo usuário. A nova lore e o nome do jogo serão definidos depois da linguagem visual; a premissa da vila atacada permanece.

| Caminho | Silhueta proposta | Materiais e cores | Equipamento original | Linguagem das habilidades |
|---|---|---|---|---|
| Tank | Ombros fortes, peito protegido, pernas articuladas | Prata fosca, azul glaciar, tecido branco | Escudo angular com núcleo circular e lança curta | Planos de luz azul que se fecham como barreiras |
| Archer | Corpo ágil, ombros livres, casaco assimétrico | Verde jade, creme, pequenos detalhes de cobre | Arco recurvo de lâminas vegetais e aljava compacta | Trilhas verdes finas e rajadas de vento |
| Warrior | Postura firme, armadura leve e cintura definida | Grafite, vermelho coral, aço claro | Espada longa com guarda bifurcada | Arcos de energia coral seguindo a lâmina |
| Support | Silhueta aberta, mangas leves, vestes em camadas | Marfim, turquesa, ouro suave | Foco flutuante formado por quatro pétalas metálicas | Ondas concêntricas e partículas suaves de restauração |
| Magician | Casaco longo dividido, linhas verticais | Índigo, violeta, detalhes prateados | Cajado com dois aros assimétricos em torno de um cristal | Geometria arcana violeta e projéteis luminosos |

Validar as dez combinações na seleção, na exploração e após recarregar o perfil.

## Próxima implementação após a revisão visual

1. Converter o personagem de referência aprovado em folha frontal, lateral e traseira com mesma anatomia e equipamento.
2. Produzir um novo modelo 3D de Warrior com malha, UV, textura e rig próprios para validar o pipeline.
3. Validar idle, caminhada, corrida, giro, ataque, reação e esquiva na câmera real.
4. Adaptar os cinco conjuntos de equipamento aos dois corpos, incluindo o foco flutuante de Support.
5. Reconstruir um trecho de vila coerente com o personagem aprovado antes de ampliar o mapa.

## Critérios verificáveis

- Concept é identificado como concept, nunca apresentado como captura de jogo.
- Modelo novo inspecionado em frente, costas e perfil, sem reutilizar o antigo corpo chibi como arte final.
- Pés em contato com o chão, arma presa à mão e sem interseções graves durante as sete ações de validação.
- Orçamento inicial por herói: até 25 mil triângulos, até três materiais, um atlas de cor de até 2048 px e até 65 ossos. Valores são orçamento de produção, não medições atuais.
- Cenário e personagem avaliados juntos em uma captura real antes da expansão de conteúdo.
- Desempenho Android medido em aparelho Mali e Adreno antes de declarar meta de FPS atingida.

## Handoff

- Entrada recebida — direção aprovada com dois protagonistas fixos.
- Entregável — duas pranchas e uma prévia interativa com dez combinações.
- Riscos e bloqueios — as malhas, os equipamentos e o fluxo de escolha ainda precisam ser integrados ao jogo.
- Aprovação para próxima etapa — estilo confirmado. Os rostos específicos são propostas desta rodada.
