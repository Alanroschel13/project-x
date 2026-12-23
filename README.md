# A Ponte dos Nomes · 0.20.0

Action RPG experimental em Godot 4.7.2, GDScript e renderizador Compatibility. Seis monstros de cinco tipos patrulham a vila simultaneamente. A Vila dos Sinos tem câmera em terceira pessoa, cenário 3D e cinco personagens 3D com malhas articuladas e rotação contínua. O Caranguejo de Bronze tem modelo 3D com pinças articuladas. Os demais adversários usam ilustrações 2D orientadas para a câmera. A exploração é individual e offline.

## Jogar

No Android ARM64, instale o APK de desenvolvimento em um aparelho de teste e abra A Ponte dos Nomes. No computador, importe project.godot na Godot 4.7.2 e pressione F5.

- Escolha uma classe por toque ou com as teclas 1 a 5. Arraste sobre o personagem ou use Q e E para girar. Confirme em Entrar na vila ou com Enter. No abrigo, toque em Classe ou pressione C para trocar.
- O primeiro início da campanha mostra o prólogo A Queda de Freixo. Use Ver prólogo na seleção ou pressione P para rever a cena.
- Caminhe até atravessar o marco de pedra. No abrigo você recupera a vida e pode trocar de perfil, arma ou traje.
- Arraste o direcional ou use WASD. Segure Atacar ou Espaço para atacar continuamente.
- A corrida acompanha a distância percorrida. Na esquiva, o herói segue na direção escolhida até terminar o avanço. Com o direcional solto, ele esquiva para a frente.
- Arraste em uma área livre ou use Q e E para girar. A câmera mantém o ângulo escolhido durante a luta.
- O círculo vermelho indica o próximo ataque. Use Esquiva ou Shift para escapar.
- Acertos geram faíscas, reação visual do alvo e efeitos sonoros por classe. As habilidades de área deixam marcas no chão.
- Use 1 a 4 para ativar habilidades. No abrigo, 1 alterna perfis, 2 troca a arma e 3 troca o traje. Veja [progressão e salvamento](Docs/warrior.md).
- No abrigo, toque em Treino ou pressione T para ensaiar em alvos imóveis. Voltar restaura a posição, os recursos e os inimigos da campanha. O contorno no chão indica o alcance do golpe de classe.
- A habilidade 1 varia por classe. Impacto interrompe ataques comuns, Corte acerta o semicírculo frontal, Rajada atravessa alvos alinhados, Emboscar aproxima o Assassino e Pulso explode ao redor do alvo.
- Ataques básicos acertam o adversário mais próximo ao alcance. Corte atinge um arco frontal e Ruptura atinge o grupo ao redor. Afastar-se ou voltar ao abrigo interrompe a perseguição. Em caso de derrota, você retorna em dois segundos.

O formato local da Godot começa com perfis novos. Não há importação de arquivos SaveGame da Unreal.

## Testar e exportar

Com Godot no PATH e Pillow para Python 3, execute `sh Tests/check.sh`. As simulações usam perfis temporários. Para o APK, instale os templates da mesma versão da Godot e configure Java, SDK Android e chave de depuração nas preferências do editor.

```sh
godot --headless --export-debug Android ../Aether.apk
adb install -r ../Aether.apk
sh Tests/android.sh SERIAL com.projectx.aether
```

O APK usa chave de depuração e identificador provisório. Não serve para publicação. Valide toque em aparelho, suspensão e retomada, gravação, consumo de memória e desempenho térmico antes de distribuir.

Para testar no navegador, execute `mkdir -p ../web`, depois `godot --headless --export-release Web ../web/index.html` e sirva a pasta web por HTTP.

A branch unreal-0.4 preserva o projeto original. Legacy contém a referência histórica, ignorada pelo editor Godot. Os conceitos de arte ficam em SourceArt e as texturas de jogo em Content/StageArt.

## Classes experimentais

| Classe | PV iniciais | Alcance básico | Característica |
|---|---:|---:|---|
| Tank | 145 | 1,76 m | Maior reserva de vida |
| Guerreiro | 100 | 1,76 m | Terceiro golpe reforçado |
| Arqueiro | 85 | 7,1 m | Maior alcance |
| Assassino | 90 | 1,51 m | Maior velocidade de movimento e ataque |
| Mago | 80 | 5,65 m | Dano adicional em inimigos até 1,7 m do alvo |

Cada classe mantém três perfis locais. O Guerreiro conserva o caminho de gravação anterior. As cinco classes compartilham o esqueleto e parte das habilidades; malha, pintura, poses e golpe são próprios de cada uma. Os ataques à distância acertam imediatamente e o projétil sinaliza o alvo visualmente. Não há servidores ou interação com outros jogadores.

## Personagens 3D a partir da arte

`Tools/sculpt` gera `Content/Heroes/*.glb` a partir das folhas Front, Back e Side. Cada peça (cabeça, tronco, braços, arma, capa) é recortada por polígono, ganha volume seguindo o contorno do desenho e recebe a própria arte projetada por frente, costas e lados. `hero.gd` anima as articulações; `ink_art.gdshader` preserva as cores pintadas e `ink.gdshader` desenha o contorno.

Para alterar um personagem, edite os polígonos em `Tools/sculpt/<classe>.py` (coordenadas em pixels das folhas) e rode, com Python 3:

```sh
pip install -r Tools/sculpt/requirements.txt
python3 Tools/sculpt/sculpt.py warrior
godot --headless --import
```

## Gravar as cinco classes

Com uma tela gráfica disponível, rode `godot --audio-driver Dummy --fixed-fps 20 --write-movie ../Demo.avi --script Tests/showcase.gd`. O roteiro simula toques por seis segundos por classe, com três passos de física de 1/60 s por quadro. A ordem é Guerreiro, Arqueiro, Tank, Assassino e Mago. Os perfis de demonstração usam prefixo próprio. O vídeo em passo fixo serve para inspecionar o combate e não mede desempenho em Android.
