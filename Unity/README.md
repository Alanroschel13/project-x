# Freixo em Unity 6

Experimento offline independente do Godot. Abra esta pasta no Unity Hub com o editor 6000.0.62f1, Android Build Support, SDK, NDK e OpenJDK. O projeto usa URP 17 e o Input Manager clássico. A primeira importação requer acesso ao registro da Unity.

## Executar

1. Aguarde o fim da importação e escolha **Freixo → Preparar vila**. O comando cria o renderizador, materiais e a cena Freixo. Os objetos da vila surgem em tempo de execução.
2. Pressione Play em 16:9 horizontal. Escolha um dos dois moradores e uma classe.
3. Use WASD, botão direito do mouse para girar, espaço para ataque, E para especial, Q para guarda e cura, R para Ruptura com 100 de Fúria. No celular arraste na esquerda, gire no centro direito e toque nos botões.
4. Avance até a sentinela. Saia do círculo antes do impacto ou use a guarda. Após a vitória, abra Evolução. A cada vitória até o nível 10 o perfil ganha um nível. A distância de pelo menos 10 m também libera o menu.

## APK de desenvolvimento

Execute nesta pasta em um ambiente com licença ativada. UNITY deve apontar para o executável do editor. Feche a instância interativa deste projeto antes do comando.

```sh
"$UNITY" -batchmode -quit -projectPath "$PWD" -buildTarget Android -executeMethod FreixoBuild.Android -logFile -
```

Saída esperada em Builds/Freixo.apk, IL2CPP ARM64, ASTC. O identificador com.projectaether.freixo.unitytest mantém esta instalação separada da versão Godot. Sem importação de saves. PlayerPrefs armazena o nível e os pontos por classe, compartilhados entre os moradores.

## Verificação sem editor

```sh
mcs -out:Checks.exe Assets/Scripts/Duel.cs Checks.cs
mono Checks.exe
```

O verificador lê as dez malhas e testa as regras de duelo. Para gerar os arquivos novamente, use Python 3.10 ou superior e execute `python3 ../Tools/unity_assets.py`. O conversor aceita apenas o layout de Tools/avatars.py.

## Critérios pendentes

- Importar sem erros, conferir o shader de rosto e a orientação de armas e articulações nos dez modelos.
- Validar colisões de câmera, movimentação simultânea com ataque e árvore de evolução em tela física.
- Gerar o APK e medir tempo de quadro, memória e aquecimento em Mali e Adreno. Meta inicial de 30 FPS sustentados por 15 minutos.
- O cenário geométrico testa escala. Falta a arte final da vila, a cinematografia do prólogo, o sistema completo de missões e a paridade de habilidades contra grupos. O protótipo combina cura e guarda e usa progressão acelerada para testes.
