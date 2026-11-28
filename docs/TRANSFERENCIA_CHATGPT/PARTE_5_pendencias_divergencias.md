# VALTHERIA — A ÁRVORE DOS MIL MUNDOS
## Exportação consolidada do projeto — Parte 5 de 5

---

## 15. PENDÊNCIAS

As pendências abaixo foram organizadas por prioridade. A classificação representa a situação conhecida nos registros disponíveis, não uma confirmação do estado atual do repositório.

### 15.1. Prioridade crítica — segurança e integridade

| Pendência | Situação conhecida | Próxima ação |
|---|---|---|
| Corrigir repetição indevida de recompensas de monstros | Problema identificado no retorno nº 002 | Verificar autorização e execução do PEDIDO nº 004 |
| Validar integridade de `game_kill5` | Análise realizada; correção não comprovada | Auditar implementação e testes no Supabase de testes |
| Preservar produção | Restrição permanente | Confirmar que nenhuma alteração atingiu produção |
| Validar concorrência nas recompensas | Risco identificado | Testar chamadas simultâneas e consistência transacional |
| Implementar PvP autoritativo | Não implementado segundo o retorno nº 002 | Projetar e testar RPC específica, após aprovação |
| Validar sincronização de combate | Não comprovada | Testes com dois clientes reais |

### 15.2. Prioridade alta — combate e animações

- Validar compatibilidade real entre o esqueleto oficial de 65 ossos e as animações Quaternius UAL1/UAL2.
- Conferir transformações, orientações, posição de repouso e nomes dos ossos.
- Validar animações em cada uma das oito raças.
- Criar ou selecionar animações específicas para:
  - Arco e flecha.
  - Lança.
  - Machado e martelo de duas mãos.
  - Adagas duplas.
  - Punhos e garras.
  - Esquiva e rolamento.
  - Ataque pesado carregado.
  - Atordoamento.
- Verificar se os modificadores raciais existentes produzem resultados consistentes.
- Validar combate PvE e PvP no mesmo ciclo de testes, conforme decisão de escopo de Robson.
- Confirmar que PC e Android utilizam o mesmo fluxo lógico de combate.

### 15.3. Prioridade alta — efeitos e desempenho

- Medir desempenho com personagens simultâneos em combate, e não apenas parados ou caminhando.
- Testar partículas, habilidades, projéteis e efeitos de impacto simultaneamente.
- Comparar o custo de processamento de diferentes configurações de partículas.
- Validar a configuração de qualidade reduzida em dispositivos móveis.
- Avaliar as seis famílias visuais de armas e os nove elementos.
- Criar efeitos específicos para lança, armas pesadas, bloqueio de escudo e arco carregado.
- Medir FPS, 1% low, uso de CPU, memória e estabilidade.

Os valores de 1.500 partículas simultâneas e `FX.amount = 0.5` foram sugestões técnicas registradas, não parâmetros finais homologados.

### 15.4. Prioridade média — conteúdo e progressão

- Completar a árvore de classes.
- Definir habilidades raciais.
- Formalizar os marcos de evolução 20, 40, 61 e 76.
- Completar o catálogo de armas e armaduras.
- Definir atributos, bônus e regras de aprimoramento.
- Completar o bestiário.
- Documentar chefes, recompensas e ciclos de reaparecimento.
- Detalhar economia, comércio, fabricação e distribuição de itens.

### 15.5. Prioridade média — mundo e interface

- Completar o mapa das regiões e biomas.
- Documentar as 15 cidades e os 23 pontos de interesse.
- Definir castelos, territórios e regras de domínio.
- Detalhar interface, HUD, inventário, habilidades, grupos e menus.
- Validar controles e legibilidade em telas menores.
- Documentar sistema de montarias, mascotes e transporte, caso permaneçam no escopo.

### 15.6. Pendências administrativas e de coordenação

| Item | Estado |
|---|---|
| PEDIDO-CLAUDE nº 004 | Aguardando confirmação de autorização e retorno de execução |
| PEDIDO-CLAUDE nº 005 | Auditoria somente de leitura preparada; aguardando autorização expressa |
| RETORNOS nº 001–003 | Recebidos e analisados |
| Atualização do estado do repositório | Necessária antes de novas alterações |
| Homologação de v29 | Não presumir |
| Publicação | Não autorizada |
| Integração na branch `main` | Não autorizada |
| Cronograma com entrega em 18/12/2026 | Proposta histórica, ainda não confirmada |

---

## 16. PROBLEMAS CONHECIDOS

### 16.1. Recompensas repetidas de monstros

O retorno nº 002 identificou que a RPC `game_kill4` aceita declarações de mortes originadas pelo cliente sem uma proteção suficiente contra repetição.

O problema foi associado à possibilidade de chamadas repetidas receberem recompensas quando as demais validações continuam sendo satisfeitas.

A análise apontou:
- Ausência de limite adequado de frequência por personagem.
- Ausência de identificador único de instância de monstro consumido uma única vez.
- Necessidade de proteção contra chamadas concorrentes.
- Possibilidade de repetição de recompensas.

Foi proposta uma primeira proteção por intervalo mínimo, limite por janela de 60 segundos e registro de alertas. A proteção por identificador único de surgimento do monstro foi indicada como evolução mais robusta.

**Atenção:** a proposta de limite de frequência, isoladamente, não comprova que o monstro realmente morreu. É uma mitigação, não uma solução completa de autoridade do servidor.

### 16.2. PvP ainda não implementado

O retorno nº 002 informou que:
- O sistema de rede sincroniza posição, grupo e presença.
- Não existe dano entre jogadores implementado.
- Não existe RPC autoritativa de ataque PvP confirmada.

A proposta foi criar `game_pvp_hit`, com validações de distância, zona segura, cooldown, atributos e HP do alvo no servidor.

Essa proposta ainda não deve ser tratada como funcionalidade entregue.

### 16.3. Limitações de animação

O conjunto atual informado contém 28 animações distribuídas em dois arquivos GLB.

Há lacunas em movimentos específicos de determinadas famílias de armas e ações de combate.

A compatibilidade do esqueleto foi apontada como provável, mas precisa de validação prática de transformações e orientação dos ossos.

### 16.4. Desempenho dos efeitos

O benchmark histórico registrou:

| Cenário | FPS informado |
|---|---:|
| 1 personagem | 120 |
| 20 personagens | 85 |
| 40 personagens | 64 |
| 40 personagens — 1% low | 37 |

Esses resultados foram obtidos em condições que não comprovam o desempenho de combate simultâneo com efeitos, habilidades e sincronização de rede.

Não há benchmark conclusivo desse cenário no material disponível.

### 16.5. Limitação de hardware

Equipamento utilizado como referência:

- Intel Core i5-13420H.
- Intel UHD integrada.
- Windows 11.

O HY-Motion foi retirado do escopo atual por limitação de hardware. Uma eventual avaliação futura em ambiente gratuito de computação remota não está autorizada como atividade corrente.

### 16.6. Conteúdo incompleto ou não documentado

Não há especificação integral disponível, nesta exportação, para:
- Árvore completa de classes.
- Todos os atributos e fórmulas de combate.
- Catálogo completo de itens.
- Lista nominal das 15 cidades.
- Lista nominal dos 23 pontos de interesse.
- Distribuição integral dos biomas.
- Bestiário completo.
- Regras completas de castelos e territórios.
- Sistema completo de fabricação e comércio.
- Especificação completa da interface.
- Modelo final de monetização.

A ausência dessas informações nesta exportação não prova que os elementos não existam no projeto. Significa apenas que não estão suficientemente documentados no contexto recuperado.

---

## 17. ARQUIVOS, LINKS E PROMPTS

### 17.1. Arquivos e scripts identificados historicamente

Os caminhos abaixo foram mencionados nos retornos anteriores. Devem ser conferidos no repositório atual antes de qualquer alteração.

| Arquivo ou caminho | Finalidade informada |
|---|---|
| `scripts/character.gd` | Personagem, carregamento e reprodução de animações |
| `scripts/combat.gd` | Combate, habilidades, dano, monstros e recompensas |
| `scripts/net.gd` | Comunicação com Supabase e sincronização |
| `scripts/fx.gd` | Biblioteca de efeitos visuais |
| `scripts/toque.gd` | Controles de toque para dispositivos móveis |
| `scripts/gesto_magico.gd` | Gestos e postura de magia |
| `scripts/habilidades_chefe.gd` | Habilidades de chefes |
| `scripts/postura_raca.gd` | Ajustes de postura por raça |
| `scripts/postura_ereta.gd` | Ajustes de postura |
| `scripts/maos_naturais.gd` | Ajustes de mãos |
| `scripts/punho.gd` | Ajustes de punhos |
| `scripts/pes_chao.gd` | Ajustes dos pés |
| `scripts/olhar_tiro.gd` | Ajustes de direção do olhar e tiro |
| `assets/chars/anims_a.glb` | Primeiro conjunto de animações |
| `assets/chars/anims_b.glb` | Segundo conjunto de animações |
| `cliente-godot/servidor/fase1_validacao.sql` | Validações SQL relacionadas às recompensas |
| `world.json` | Dados do mundo e elementos |
| `d39_teste_online.sh` | Script de teste online citado no retorno |
| `medir_fluidez` | Ferramenta ou script de benchmark; caminho exato não disponível |

### 17.2. Repositório e serviços

| Serviço | Referência disponível | Observação |
|---|---|---|
| GitHub | `gestaoativapi/valtheria` | Nome histórico do repositório; URL exata não confirmada |
| Supabase de testes | `valtheria-testes` | Ambiente autorizado para testes, sujeito à confirmação atual |
| Supabase produção | Projeto histórico separado | Não acessar nem modificar |
| Netlify | Projeto de site | Publicação/site congelado conforme orientação histórica |
| Godot | 4.7.2 | Engine do cliente |
| Blender | Ferramenta de modelagem | Disponível no fluxo de produção |
| MakeHuman/MPFB2 | Modelagem de personagens | Ferramentas consideradas |
| Android SDK/apksigner | Build e assinatura Android | Utilizados no fluxo de APK |

Identificadores históricos dos projetos Supabase:

- Testes: `mxhhqxvrryvqcsvokyla`
- Produção: `irpzdghikvoezfeodyiq`
- Região histórica informada: `us-east-1`

Esses identificadores são apenas referências históricas. Não devem ser utilizados para executar operações sem conferir o ambiente e a autorização correspondente.

**Não incluir senhas, tokens, chaves privadas ou credenciais nesta documentação.**

### 17.3. Ferramentas e fontes de recursos

Ferramentas e fontes consideradas no projeto:

- Godot.
- Git e GitHub.
- Supabase no plano gratuito.
- Netlify no plano gratuito.
- Blender.
- MakeHuman/MPFB2.
- Quaternius.
- Kenney.
- Poly Haven.
- ambientCG.
- Krita.
- GIMP.
- Inkscape.
- Audacity.
- Freesound, priorizando conteúdos CC0.
- Android SDK e apksigner.

Toda utilização de modelos, texturas, animações, sons e outros recursos externos deve passar por conferência de licença e atribuição, quando exigida.

Ferramentas pagas e serviços com créditos pagos estão fora do escopo autorizado, incluindo Meshy, Mixamo, Tripo e Hi3D.

### 17.4. Prompts e referências criativas

Foram identificados os seguintes trabalhos e solicitações anteriores:

**A. Projeto Master de Evolução — Claude**
- Documento em Markdown.
- Orientação para evolução incremental do MMORPG.
- Preservação da arquitetura, sistemas e conteúdo existentes.
- O texto integral original não está disponível nesta exportação.

**B. Projeto Visual Mestre — Claude**
- Estilo gráfico semirrealista.
- Câmera em terceira pessoa.
- Prioridade para experiência completa.
- Referências visuais em Lineage 2 e Genshin Impact.
- O texto integral original não está disponível nesta exportação.

**C. Dragonites humanoides**
- Solicitação de imagem de Dragonites humanoides para MMORPG.
- Alta resolução e qualidade gráfica aprimorada.
- Referência visual para a raça Dragonite.

**D. Prompt de arma original em Three.js**
- Uma arma original de fantasia.
- Referência técnica anterior em Three.js r170.
- Ícone centralizado e inclinado a 45 graus.
- PNG com fundo transparente.
- Resolução 1024 × 1024.
- Sem texto, moldura ou logotipo.
- Iluminação de estúdio e brilho suave na gema.
- Sem copiar armas de jogos existentes.

Esse prompt pertence a uma exploração anterior e não altera a decisão atual de utilizar Godot 4.7.2 no cliente.

**E. HY-Motion**
- Foi considerado como alternativa de animação.
- Está fora do escopo atual por limitação de hardware.
- Não deve ser reintroduzido sem nova avaliação e autorização.

Os textos integrais dos prompts originais precisam ser recuperados das conversas ou arquivos de origem se houver necessidade de reprodução literal.

---

## 18. DIVERGÊNCIAS E DECISÕES A PRESERVAR

### 18.1. PvE e PvP no primeiro teste

- **Decisão de Robson:** avaliar combate contra monstros e PvP entre dois jogadores no primeiro ciclo de teste.
- **Avaliação técnica:** o PvE está mais avançado; o PvP exige implementação autoritativa no servidor.
- **Situação:** a decisão de escopo de Robson prevalece, mas a implementação ainda precisa ser realizada e validada.

### 18.2. Oito raças desde o início

- **Decisão de Robson:** manter as oito raças no escopo desde o início.
- **Proposta técnica anterior:** validar primeiro humano e elfo e depois expandir.
- **Conciliação:** humano e elfo podem ser usados como primeira etapa técnica de validação, sem retirar as outras seis raças do escopo final do teste.

As oito raças são:
1. Humano.
2. Elfo.
3. Elfo Negro.
4. Orc.
5. Gigante de Gelo.
6. Anão.
7. Beastman.
8. Dragonite.

### 18.3. Efeitos e elementos

- **Decisão de Robson:** considerar todas as classes, famílias e elementos no escopo visual.
- **Restrição técnica:** o desempenho deve ser preservado em PC e Android.
- **Situação:** a abrangência visual está definida como objetivo; a matriz final de efeitos e os limites de desempenho ainda precisam ser testados.

Os nove elementos identificados são:
1. Fogo.
2. Gelo.
3. Água.
4. Luz.
5. Sombra.
6. Natureza.
7. Terra.
8. Vento.
9. Relâmpago.

Não classificar Arcano como décimo elemento sem nova decisão.

### 18.4. GPU ou CPU para partículas

- **Proposta de Claude:** manter `CPUParticles3D`, considerando a Intel UHD e o renderizador Compatibility.
- **Avaliação técnica:** não há benchmark comparativo suficiente para uma decisão definitiva.
- **Situação:** manter a implementação existente até que testes comparativos justifiquem mudança.

### 18.5. Segurança das recompensas

- **Proposta inicial:** intervalo mínimo, limite por janela e alertas.
- **Evolução técnica recomendada:** identificador único de surgimento do monstro, consumido uma única vez pelo servidor.
- **Situação:** não tratar a primeira mitigação como garantia completa de integridade.

Os parâmetros de 0,8 segundo e limite por nível foram exemplos propostos, não valores finais aprovados.

### 18.6. HY-Motion

- Foi considerado anteriormente.
- Foi retirado do escopo atual por limitação de hardware.
- Não deve gerar despesa ou consumo de créditos.

### 18.7. Prazo

- A data de 18/12/2026 foi considerada como possível marco.
- Os dias 21 e 22/12/2026 foram propostos como reserva para correções.
- Nenhuma dessas datas deve ser tratada como compromisso definitivo sem atualização do estado real do projeto.

### 18.8. Ambiente de produção e homologação

As regras são permanentes:

- Testes devem ocorrer no ambiente isolado.
- Produção não deve ser modificada.
- A branch `main` permanece protegida.
- Não realizar merge ou publicação sem autorização.
- Nenhuma implementação é considerada homologada apenas porque Claude informou que terminou.
- Robson é o responsável pela decisão final de aceitação.

---

# 19. ESTADO DE CONTINUIDADE DO PROJETO

## 19.1. Última referência histórica

| Item | Última informação disponível |
|---|---|
| Versão de referência | v29 |
| Commit de referência | `08c1c25` |
| Branch | `base-teste` |
| Engine | Godot 4.7.2 |
| Backend | Supabase |
| Ambiente de testes | `valtheria-testes` |
| Regressões | Zero falhas reportadas |
| Executáveis | PC e Android reportados como entregues |
| APK | Assinatura reportada |
| Publicação | Não autorizada |
| Homologação final | Não confirmada |

**Importante:** esses dados são a última referência histórica conhecida, não uma auditoria atual do repositório.

## 19.2. Situação das solicitações ao Claude

| Documento | Tipo | Situação |
|---|---|---|
| RETORNO nº 001 | Diagnóstico de animações | Recebido |
| RETORNO nº 002 | Diagnóstico de combate, segurança e rede | Recebido |
| RETORNO nº 003 | Diagnóstico de efeitos visuais | Recebido |
| PEDIDO nº 004 | Correção de segurança das recompensas | Aguardando confirmação de autorização e retorno |
| PEDIDO nº 005 | Auditoria de continuidade, somente leitura | Aguardando autorização expressa |

Não presumir que os pedidos nº 004 ou nº 005 foram autorizados ou executados.

## 19.3. Procedimento obrigatório para continuidade

1. Conferir a situação atual do repositório.
2. Identificar branch, commit e alterações posteriores à v29.
3. Verificar o estado dos pedidos nº 004 e nº 005.
4. Comparar os resultados com os RETORNOS nº 001, 002 e 003.
5. Separar funcionalidades implementadas, propostas, pendentes e não testadas.
6. Emitir avaliação técnica e recomendação.
7. Aguardar decisão expressa de Robson.
8. Preparar autorização específica para Claude Code.
9. Conferir o retorno e as evidências.
10. Solicitar homologação somente depois dos testes.

## 19.4. Regras de governança

- ChatGPT coordena, documenta, analisa e prepara solicitações.
- Claude Code executa as tarefas autorizadas.
- Robson decide e autoriza.
- ChatGPT não acessa diretamente o repositório nem executa comandos no Claude Code.
- Nenhuma tarefa deve ser considerada concluída sem retorno verificável.
- Nenhuma alteração deve ser feita em produção.
- Não apagar, substituir ou reconstruir sistemas existentes sem autorização.
- Preservar a arquitetura e as funcionalidades já operacionais.
- Toda alteração deve ser incremental, isolada e testável.
- Exigir testes de regressão e validação PC/Android quando aplicável.
- Não contratar serviços, consumir créditos pagos ou criar assinaturas.
- Não publicar nem integrar na `main` sem autorização expressa.

---

## 20. ORIENTAÇÃO PARA O PRÓXIMO CICLO

O próximo ciclo deve começar com uma auditoria de continuidade, e não com novas implementações.

A prioridade é descobrir o que efetivamente aconteceu depois da v29, especialmente em relação à correção de recompensas, às animações, ao combate e aos efeitos.

A partir dessa auditoria, o projeto deve ser atualizado com:

- Estado real do código.
- Alterações efetivamente realizadas.
- Evidências dos testes.
- Pendências ainda abertas.
- Divergências entre o planejamento e a implementação.
- Riscos técnicos.
- Próxima tarefa recomendada.

**Nenhuma proposta deve ser confundida com execução. Nenhuma execução deve ser confundida com homologação.**

# FIM DA EXPORTAÇÃO — PARTE 5 DE 5

Documento consolidado com base nas informações históricas disponíveis na conversa. A recuperação de documentos originais, prompts integrais e arquivos do repositório poderá complementar esta versão, mas não deve ser substituída por suposições.
