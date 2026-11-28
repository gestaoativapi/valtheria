# Montar o projeto de testes do zero (28/11/2026)

Projeto: `valtheria-testes` (femepknrkbsvdxjwwrlf) na conta robsonibr26 (sa-east-1). Montado e conferido em 28/11/2026: 78 funções idênticas ao teste antigo (md5), 33 tabelas com RLS, 3 políticas, gatilho de cadastro, tempo real em chat/events/node_state, 332 itens, 2.649 nós, 185 classes, 1.193 habilidades, castelos sem dono; Edge Function signup sem JWT; confirmação de e-mail desligada. Rodar no SQL Editor, nesta ordem:
1. `01_migracoes_producao.sql` — as 13 migrações do jogo lidas da produção (gatilhos desligados na carga).
2. `02_dados_referencia.sql` — raças, classes, itens, receitas, lojas, missões, drops, famílias de monstros, cidades, teleportes, portais, nós de coleta e castelos (sem dono). Nada de jogador.
3. `03_migracoes_testes.sql` — fase 3 (habilidades e grupo), troca de classe, pedido 004 (ritmo de abates), pedido 006 (PvP no servidor).
4. `04_dados_fase3.sql` — 185 classes e 1.193 habilidades do banco novo.
5. `05_funcoes_finais.sql` — as 78 funções exatamente como estavam no teste antigo.
Depois: Edge Function `signup` igual à da produção, "Confirm email" desligado, e `teste/d39_teste_online.sh` para conferir.
