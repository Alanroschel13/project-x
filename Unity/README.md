# Freixo em Unity 6

Experimento offline independente do Godot. Abra esta pasta no Unity Hub com o editor 6000.0.62f1, Android Build Support, SDK, NDK e OpenJDK. O projeto usa URP 17 e o Input Manager clássico. A primeira importação requer acesso ao registro da Unity.

## Executar

1. Aguarde o fim da importação e escolha **Freixo → Preparar vila**. O comando cria o renderizador, materiais e a cena Freixo. Os objetos da vila surgem em tempo de execução.
2. Pressione Play em 16:9 horizontal. Escolha um dos dois moradores e avance pelos seis quadros do ataque. No selo, escolha Trevas (+12 de dano na Ruptura) ou Luz (pelo menos 1 s de proteção). Depois escolha a classe. Pular antes da escolha preserva a afinidade anterior do morador ou deixa o selo neutro. Rever o prólogo permite trocar a afinidade sem gastar pontos.
3. Use WASD, botão direito do mouse para girar, espaço para ataque, E para especial, Q para guarda e cura, Shift para esquiva, R para Ruptura com 100 de Fúria. No celular arraste na esquerda, gire no centro direito e toque nos botões. Segure Ataque para encadear golpes em alcance. A esquiva usa a direção do movimento ou recua quando o controle está solto. A janela dura 0,32 s com recarga de 2,4 s. Na seleção, arraste sobre o herói para girá-lo.
4. Entre em **Explorar a ilha**. Abra **Mapa** (M), selecione um dos oito lugares pelo número ou nome e marque o destino. O quadrado amarelo indica sua posição. A direção na tela é relativa à câmera e aponta em linha reta. Para cruzar o rio, procure uma das três pontes.
5. Chegue a até 7 m de um marco para registrar uma memória e liberar a viagem rápida. As descobertas ficam salvas por morador, inclusive ao trocar de classe. Cada entrada começa na praça.
6. Nos Arcos de Oren, **Desafiar a sentinela** inicia o duelo opcional. Afastar-se mais de 11 m do centro encerra a tentativa. Saia do círculo antes do impacto ou use a guarda. Cada vitória rende um nível até o nível 10. Abra **Evolução** durante a exploração para gastar pontos.

## Ilha

A praça, o bosque, o lago, a montanha, as ruínas, os moinhos, o porto e o jardim compartilham um único terreno. O mapa e a geometria usam o mesmo eixo norte (+Z). O arquivo Valley.bytes contém destinos, alturas, máscara de passagem em células de 50 cm e lotes indexados com cores por vértice. As fachadas são externas. Não há natação nem navegação nos barcos.

Para reconstruir os recursos, rode `python3 Tools/valley/build.py` na raiz com NumPy, SciPy e Pillow. O gerador verifica as trilhas e a conectividade. Checks.cs valida novamente o binário empacotado, os índices e o acesso a pé aos oito marcos.

## Câmeras na ilha

Use **2D**, **2,5D** ou **3D** na barra superior durante a partida. A tecla **C** alterna os modos no computador. O modo escolhido fica salvo no dispositivo. O zoom de cada modo é independente durante a sessão. Use pinça na metade direita, fora da interface, ou a roda do mouse.

| Modo | Enquadramento | Movimento |
|---|---|---|
| 2D | Ortográfico vertical com uma seta dourada à frente do herói | Norte fixo no alto da tela |
| 2,5D | Ortográfico isométrico com giro de 45° e inclinação de 35,26° | O direcional compensa a perspectiva inclinada |
| 3D | Perspectiva em terceira pessoa, padrão inicial | Arraste à direita para girar e inclinar |

Os três modos usam os mesmos modelos 3D, colisões, ataques e esquivas. A seleção de classes sempre usa perspectiva. Casas e copas que cobrem o herói são ocultadas temporariamente, mantendo a colisão das casas. O build testa projeção, enquadramento e controle nos extremos de zoom em 16:9, 20:9 e 4:3.

No celular, alterne os modos enquanto anda e ataca, passe junto às casas, faça uma pinça em cada vista, volte à seleção e reabra o app para conferir a preferência.

## APK de desenvolvimento

No editor, selecione Android em File → Build Profiles e use Switch Platform. Depois use **Freixo → Gerar APK de teste**. O comando valida os recursos antes do build e procura o manifesto, libunity.so e libil2cpp.so ARM64 no APK gerado.

Para usar a linha de comando, execute nesta pasta em um ambiente com licença ativada. UNITY deve apontar para o executável do editor. Feche a instância interativa deste projeto antes do comando.

```sh
"$UNITY" -batchmode -quit -projectPath "$PWD" -buildTarget Android -executeMethod FreixoBuild.Android -logFile -
```

Saída esperada em Builds/Freixo.apk, IL2CPP ARM64, ASTC. O identificador com.projectaether.freixo.unitytest mantém esta instalação separada da versão Godot. Sem importação de saves. PlayerPrefs armazena o nível e os pontos por classe, compartilhados entre os moradores.

## APK pelo GitHub, sem instalar o editor

O workflow **APK Unity** (`.github/workflows/unity.yml`) baixa o editor em uma máquina do GitHub, gera o APK e o publica como artefato. O computador local não precisa do editor, do SDK nem do NDK.

Configuração única, possível pelo celular e sem instalar nada:

1. Crie uma conta gratuita em [id.unity.com](https://id.unity.com) com e-mail e senha próprios. Contas que entram pelo Google ou Apple precisam definir uma senha. A verificação em duas etapas impede a ativação automática.
2. No GitHub, em Settings → Secrets and variables → Actions, crie `UNITY_EMAIL` e `UNITY_PASSWORD`. Nunca coloque esses valores no repositório, que é público.

O build ativa a licença Unity Personal na máquina do GitHub e a devolve ao terminar.

Depois, cada alteração em `Unity/` gera um APK novo. Abra a execução em Actions e baixe **Freixo-APK**. Sem os secrets, o workflow executa apenas a verificação de regras e modelos.

## Verificação sem editor

```sh
mcs -out:Checks.exe Assets/Scripts/Opening.cs Assets/Scripts/Duel.cs Assets/Scripts/Stance.cs Checks.cs
mono Checks.exe
```

O verificador lê as dez malhas e testa as regras de duelo. Ele também percorre a animação (`Stance.cs`): parado, o herói fica exatamente na pose da ilustração.

## Heróis

Os dez personagens saem das ilustrações `Docs/ArtDirection/Concepts/homem.png` e `mulher.png`:

```sh
pip install numpy scipy opencv-python-headless
python3 ../Tools/heroes/build.py            # todos
python3 ../Tools/heroes/build.py m_warrior  # apenas um
```

Cada peça da roupa é um contorno sobre a arte, inflado em volume ou enrolado em torno do corpo, com a própria pintura como textura. Costas e áreas cobertas são pintadas com os mesmos tecidos e emblemas. O rosto vem do retrato `Moradores.png` e o cabelo é feito de mechas 3D. Cada herói gera um modelo `<nome>.bytes` e uma textura `h_<nome>.png`, desenhados pelo shader `Hero`. **Não edite esses arquivos à mão** e não execute `Tools/unity_assets.py`: ele pertence à versão anterior e sobrescreveria os modelos.

## Critérios pendentes

- Importar sem erros, conferir o shader de rosto e a orientação de armas e articulações nos dez modelos.
- Validar colisões de câmera, movimentação simultânea com ataque e árvore de evolução em tela física.
- Gerar o APK e medir tempo de quadro, memória e aquecimento em Mali e Adreno. Meta inicial de 30 FPS sustentados por 15 minutos.
- Validar no aparelho o custo da ilha e o alinhamento dos pés nas encostas. Falta a arte final da vila, a animação do prólogo ilustrado, o sistema completo de missões e a paridade de habilidades contra grupos. O protótipo combina cura e guarda e usa progressão acelerada para testes.

## Inspeção dos protagonistas

Na seleção use **Aproximar**, arraste o modelo e alterne as classes. O zoom e o ângulo são preservados. Na vila, use dois dedos na metade direita fora dos botões, ou a roda do mouse. A câmera 3D recua ao entrar em combate.

Checks.cs valida índices, números finitos e as coordenadas das texturas. Ainda é necessário verificar visualmente as costuras, a posição da arma durante o ataque e o desempenho no aparelho.
