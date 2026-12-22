# Projeto Aether

Protótipo 0.4 da Ponte dos Nomes. Saia do abrigo, vença um combate na margem, três na ponte e enfrente o Sineiro no pátio. O círculo vermelho mostra o alcance do próximo golpe. O HUD usa poses estáticas e o mesmo cenário em todas as arenas.

## Executar

Com Unreal Engine 5.6 e toolchain C++ instalados, gere os arquivos de projeto de Aether.uproject, compile AetherEditor em Development Editor, abra o projeto e use Play em janela separada. O mapa Entry usa AAetherMode. A versão 5.6 é provisória.

Use WASD para andar, Espaço para avançar ou atacar e Shift para esquivar. No celular use o direcional esquerdo e os botões à direita. Segure ataque para encadear três golpes. Solte e pressione de novo após cada combate. A passagem recupera até 20 PV. Vitória ou derrota permite voltar ao abrigo.

## Verificar

Execute `sh Tests/check.sh` com Python 3 e g++ no Linux. O teste cobre a lógica independente da engine. Para verificar a integração, compile o módulo, teste dois toques simultâneos e repita o duelo em ARM64 com ASTC. Registre tamanho, tempos de frame, PSS e temperatura em Mali e Adreno.

## Gate 0

A integração Unreal e o empacotamento Android ainda precisam ser validados. A simulação roda no controlador em passos de 120 Hz. O HUD desenha o estado. Próximo marco técnico — validar o primeiro flipbook Paper2D e o toque simultâneo.

## QA Android

Com o APK instalado e o aparelho dedicado desbloqueado, consulte `adb devices`. Execute `sh Tests/android.sh SERIAL PACOTE` na raiz usando o identificador real da build. O script abre o app e pede confirmação no abrigo e no chefe para registrar telas, memória, estado térmico, frames e logs em Saved/QA. Mantenha essas capturas locais, pois podem conter dados do aparelho. Confira se as telas correspondem às etapas e se o ataque funciona durante o movimento.

O tempo reportado por am start depende do estado anterior do processo. O gfxinfo pode omitir frames da superfície da Unreal. Meça o P95 de apresentação com Perfetto FrameTimeline em aparelho compatível. Compare sessões de 30 minutos em Mali e Adreno, registrando FPS nos minutos 5–10 e 25–30, PSS e estado térmico. Emulação serve para verificar fluxo e controles.

## Arte da fase 1

Os PNGs gerados por IA em Content/StageArt são carregados uma vez por HUD via FImageUtils. Recuse a importação automática desses PNGs no editor para evitar duplicar texturas. A configuração UFS inclui os arquivos originais na distribuição de teste. O custo de decodificação na abertura e a memória das texturas sem compressão precisam ser medidos. Para produção, migrar para texturas importadas ASTC e flipbooks Paper2D.

Execute `python3 Tests/art.py` com Pillow para validar as texturas e `python3 Tools/preview.py` para criar Saved/Ponte.html. A página compara as poses sem executar a engine. Verificar no Android a ordem por profundidade, o espelhamento, a posição dos pés nos limites da faixa e a leitura do alerta de ataque.

## Progressão e build de desenvolvimento

Consulte [controles, habilidades e perfis](Docs/warrior.md). Em Linux com Unreal Engine 5.6 configurada para Android, defina UE_ROOT e execute `bash Tools/build-android.sh`. O script verifica o SDK via Turnkey, solicita ASTC e confere a presença da biblioteca ARM64 no APK. Logs e artefatos ficam em Saved/Builds. O fluxo de distribuição AAB ainda está pendente.

No Windows com Python 3, Visual Studio e Unreal 5.6 configurada para Android, execute na raiz pelo PowerShell. Ajuste o caminho se necessário.

```powershell
$env:UE_ROOT = 'C:\Program Files\Epic Games\UE_5.6'
py -3 Tools/build_android.py
```

O teste de comandos substitui RunUAT por uma simulação. A presença da biblioteca no arquivo indica a ABI declarada e ainda exige instalação e teste no aparelho.
