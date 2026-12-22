# Projeto Aether

Protótipo 0.1 do duelo da primeira fase. O Guerreiro enfrenta o Sineiro em uma faixa horizontal. Formas geométricas temporárias representam os combatentes. A faixa vermelha avisa onde o golpe vai cair.

## Executar

Com Unreal Engine 5.6 e toolchain C++ instalados, gere os arquivos de projeto de Aether.uproject, compile AetherEditor em Development Editor, abra o projeto e use Play em janela separada. O mapa Entry usa AAetherMode. A versão 5.6 é provisória.

Use A/D para andar, Espaço para atacar e Shift para esquivar. No celular use os quatro botões inferiores. Segure ataque para encadear três golpes. Após vitória ou derrota, solte e pressione ataque para reiniciar.

## Verificar

Execute `sh Tests/check.sh` com Python 3 e g++ no Linux. O teste cobre a lógica independente da engine. Para verificar a integração, compile o módulo, teste dois toques simultâneos e repita o duelo em ARM64 com ASTC. Registre tamanho, tempos de frame, PSS e temperatura em Mali e Adreno.

## Gate 0

A integração Unreal e o empacotamento Android ainda precisam ser validados. Simulação no HUD apenas para o teste de combate. Antes de expandir, mover atualização para o gameplay, integrar o Guerreiro Paper2D e validar o custo do primeiro flipbook. Consulte [a fase inicial](Docs/stg_001.md).
