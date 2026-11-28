# Auditoria de continuidade — 28/11/2026

Equivale ao PEDIDO 005 do ChatGPT (somente leitura). Compara a exportação do ChatGPT (partes 1 a 5) com o repositório real.

## Estado real do repositório

| Item | ChatGPT (histórico) | Real em 28/11 |
|---|---|---|
| Referência | v29, commit 08c1c25 | v45, branch `base-teste`, 79 commits depois da v29 |
| Motor | Godot 4.7.2 | Godot 4.7.2 — confirmado como único motor em 27/11 (web e protótipo Unity retirados da `base-teste`) |
| `main` | protegida | intacta (versão web congelada) |
| Produção Supabase | não tocar | intacta (irpzdghikvoezfeodyiq) |
| Regressão | 0 falhas (v29) | 0 falhas em 27/11 (9 passos, inclui sensação de golpe e caminhos do projeto) |
| Documentação mestre | "não recuperada" | `docs/VALTHERIA_DOCUMENTACAO_MESTRE/` (bíblia, mundo, raças, armas, combate, VFX, desempenho, roadmap) |

## Pedidos

| Pedido | ChatGPT | Real |
|---|---|---|
| 004 — ritmo de abates | aguardando | **Executado em 22/11** no projeto de testes: 0,8 s entre abates, 70 por minuto, trava por personagem, alertas, funções internas fechadas ao cliente; reversão em `servidor/pedido004_reverter.sql`. Falta o token único por monstro (evolução recomendada). |
| 005 — animações UAL (humano/elfo) | aguardando | **Executado em 23/11 (v30)**: animações UAL 1 e 2 (Quaternius CC0) em `assets/chars/anims_c.res`, sem tocar nas 28 oficiais. Depois levadas às 8 raças (decisão de 23/11). |
| 006 — PvP com servidor como autoridade | não existia | **Executado em 23/11** no projeto de testes: `game_pvp2` (trava as duas linhas, recarga 3 s, distância, zona de paz), `game_pvp` antiga fechada; trava de PvP no cliente (Ctrl + habilidade). |
| Benchmark de efeitos CPU × GPU | aberto | Medido em 23/11 (20 personagens das 8 raças lançando efeitos); partículas de CPU mantidas; em 27/11 auras longe da câmera param e o celular usa metade. |

## Divergências encontradas

1. **Elementos.** `classes_v2.json` usa 8 (luz, sombra, fogo, gelo, vento, terra, raio, água); `fx.gd` tem cores para 13 (os 8 + natureza, veneno, arcano, espírito, sangue). O ChatGPT fala em 9 (com natureza). **Decisão pendente de Robson.**
2. **Raças.** O ChatGPT lista "Elfo"; o jogo tem elfo (claro) e elfo negro — iguais em número (8). Homem-fera: crocodilo saiu em 19/11.
3. **Banco de testes.** As mudanças de servidor dos pedidos 004 e 006 e das fases 1–3 estão no projeto de testes antigo (mxhhq…). O texto completo do 006 está só no histórico de migrações daquele projeto: **exportar antes de excluir**.
4. **Governança.** O fluxo SOL/RET/PAR com Robson levando mensagens entre os dois agentes é substituído (decisão de 27/11) por um só local: o agente Valtheria no Claude, com cronograma em artefato. Mantém-se do ChatGPT: critério de aceite, testes, evidências, como desfazer, nada em produção/main sem autorização.

## O que existe no código (inventário por sistema)

| Sistema | Situação real |
|---|---|
| Personagens 8 raças, 2 sexos | Existe, com corpos próprios; defeitos de detalhe ainda relatados por Robson |
| Animações | 28 oficiais + UAL (anims_c) |
| Combate PvE | Existe (combat.gd), recompensas validadas no servidor de testes |
| PvP | Existe no servidor de testes (game_pvp2) e no cliente (trava) — falta teste de Robson com 2 jogadores reais |
| PK / karma | Referências no cliente (pvp.gd, ui.gd); regras não aprovadas |
| Grupo (party) | Existe (grupo.gd): barra, divisão de recompensas, habilidades de grupo (fase 3) |
| Classes | 185 classes e 1.193 habilidades em dados; marcos 1/20/40/76 (o 61 saiu); janela de classes e árvore |
| Equipamentos | Graus NG–SS, encantamento até +16 com brilho, Relíquias S/SS (27/11) |
| Loja NPC, mercado, encantar, bolsa, habilidades | Janelas existem |
| Craft | 196 receitas nos dados; forjas nas vilas — fluxo de jogo a conferir |
| Clã, castelos (10 no mapa), pets, montarias | Não funcionam como sistema (só cenário/nomes) |
| Mundo | 3×3 km, 15 cidades, 17 vilas, 10 castelos, 6 chefes com habilidades, 8 vilas raciais |
| Missões | Poucas; modo história não montado |
| Monetização | Não definida |
