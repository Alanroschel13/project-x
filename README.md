# A Ponte dos Nomes · 0.9.1

Action RPG experimental em Godot 4.7.2, GDScript e renderizador Compatibility. Seis monstros de cinco tipos patrulham a vila simultaneamente. A Vila dos Sinos tem câmera em terceira pessoa, cenário e Guerreiro modelados em 3D. O Caranguejo de Bronze tem modelo 3D com pinças articuladas. Os demais adversários usam ilustrações 2D orientadas para a câmera. A exploração é individual e offline.

## Jogar

No Android ARM64, instale o APK de desenvolvimento em um aparelho de teste e abra A Ponte dos Nomes. No computador, importe project.godot na Godot 4.7.2 e pressione F5.

- Caminhe até cruzar a linha verde. No abrigo você recupera a vida e pode trocar de perfil, espada ou traje.
- Arraste o direcional ou use WASD. Segure Atacar ou Espaço para encadear três golpes.
- Arraste em uma área livre ou use Q e E para girar. A câmera mantém o ângulo escolhido durante a luta.
- O círculo vermelho indica o próximo ataque. Use Esquiva ou Shift para escapar.
- Use 1 a 4 para ativar habilidades. No abrigo, 1 alterna perfis, 2 troca a espada e 3 troca o traje. Veja [progressão e salvamento](Docs/warrior.md).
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
