# Freixo em Unity 6

Experimento offline independente do Godot. Abra esta pasta no Unity Hub com o editor 6000.0.62f1, Android Build Support, SDK, NDK e OpenJDK. O projeto usa URP 17 e o Input Manager clássico. A primeira importação requer acesso ao registro da Unity.

## Executar

1. Aguarde o fim da importação e escolha **Freixo → Preparar vila**. O comando cria o renderizador, materiais e a cena Freixo. Os objetos da vila surgem em tempo de execução.
2. Pressione Play em 16:9 horizontal. Escolha um dos dois moradores e avance pelos seis quadros do ataque. No selo, escolha Trevas (+12 de dano na Ruptura) ou Luz (pelo menos 1 s de proteção). Depois escolha a classe. Pular antes da escolha preserva a afinidade anterior do morador ou deixa o selo neutro. Rever o prólogo permite trocar a afinidade sem gastar pontos.
3. Use WASD, botão direito do mouse para girar, espaço para ataque, E para especial, Q para guarda e cura, Shift para esquiva, R para Ruptura com 100 de Fúria. No celular arraste na esquerda, gire no centro direito e toque nos botões. Segure Ataque para encadear golpes em alcance. A esquiva usa a direção do movimento ou recua quando o controle está solto. A janela dura 0,32 s com recarga de 2,4 s. Na seleção, arraste sobre o herói para girá-lo.
4. Avance até a sentinela. Saia do círculo antes do impacto ou use a guarda. Após a vitória, abra Evolução. A cada vitória até o nível 10 o perfil ganha um nível. A distância de pelo menos 10 m também libera o menu.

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
mcs -out:Checks.exe Assets/Scripts/Opening.cs Assets/Scripts/Duel.cs Checks.cs
mono Checks.exe
```

O verificador lê as dez malhas e testa as regras de duelo. Para gerar os arquivos novamente, use NumPy, FFmpeg e Python 3.10 ou superior e execute `python3 ../Tools/unity_assets.py`. O módulo unity_tailor.py adapta os trajes apenas para a Unity. O conversor aceita apenas o layout de Tools/avatars.py.

## Critérios pendentes

- Importar sem erros, conferir o shader de rosto e a orientação de armas e articulações nos dez modelos.
- Validar colisões de câmera, movimentação simultânea com ataque e árvore de evolução em tela física.
- Gerar o APK e medir tempo de quadro, memória e aquecimento em Mali e Adreno. Meta inicial de 30 FPS sustentados por 15 minutos.
- O cenário geométrico testa escala. Falta a arte final da vila, a animação do prólogo ilustrado, o sistema completo de missões e a paridade de habilidades contra grupos. O protótipo combina cura e guarda e usa progressão acelerada para testes.

## Inspeção dos protagonistas

Na seleção use **Aproximar**, arraste o modelo e alterne as classes. O zoom e o ângulo são preservados. Na vila, use dois dedos na metade direita fora dos botões, ou a roda do mouse. A câmera recua ao entrar em combate.

O conversor usa as superfícies de Tools/unity_portrait.py e o acabamento de Tools/unity_tailor.py. Cada protagonista tem uma cabeça compartilhada entre classes. As ilustrações em Docs/ArtDirection/Concepts fornecem o tecido frontal. A capa, os cabelos e os acessórios são geometria 3D. Checks.cs valida índices, números finitos e as coordenadas das texturas. Ainda é necessário verificar visualmente as costuras, a posição da arma durante o ataque e o desempenho no aparelho.
