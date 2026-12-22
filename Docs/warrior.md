# Guerreiro • primeiro ciclo

Valores experimentais para a travessia. Cada caranguejo rende 20 XP, o lanceiro e a mariposa rendem 25 cada, o mestre rende 40 e o Sineiro rende 90. Cada 100 XP concede um nível, até 900 XP no nível 10. O poder aumenta imediatamente. A vida é restaurada no abrigo. Cada nível após o primeiro acrescenta 5 PV máximos e 1 de dano.

No abrigo, 1 alterna entre os três perfis. 2 troca a espada e 3 troca o traje. Os botões de toque equivalem às teclas. Cada nível de 1 a 3 libera uma opção de cada tipo. Espadas concedem 0, 3 ou 6 de dano adicional. Trajes concedem 0, 10 ou 20 PV máximos. A arte dos equipamentos ainda é compartilhada.

No combate, a barra dourada representa Fúria. A aventura começa com 30 de 100 pontos. Um ataque básico que acertar concede 10. As habilidades usam um toque por ativação.

| Tecla | Habilidade | Fúria | Recarga | Efeito |
|---|---|---:|---:|---|
| 1 | Corte | 15 | 2 s | 24 + poder até 2,8 m |
| 2 | Guarda | 20 | 4 s | Evita dano por 1,5 s |
| 3 | Cura | 25 | 6 s | Recupera até 30 PV |
| 4 | Ruptura | 40 | 5 s | 55 + poder até 2 m |

Os perfis locais user://warrior_1.cfg a user://warrior_3.cfg guardam versão, XP, espada e traje após cada abate ou troca de equipamento. Reiniciar o aplicativo volta ao abrigo no perfil 1. Não há retomada de luta em curso. Uma gravação falha bloqueia a troca de perfil até nova tentativa pelo botão de slot. Se a leitura falhar, selecione outro perfil.

## Verificação pendente no Android

1. Ganhar 200 XP no primeiro perfil, selecionar equipamento 3 e encerrar o aplicativo.
2. Reabrir e conferir nível 3, equipamento 3 e 130 PV. Trocar para um perfil vazio e conferir 100 PV.
3. Usar apenas um perfil de teste para verificar rejeição de versão desconhecida. Confirmar que o arquivo não foi sobrescrito.
4. Verificar movimento com ataque e habilidade simultâneos no toque e medir o tempo de gravação ao final do combate.
