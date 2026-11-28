# VALTHERIA — A ÁRVORE DOS MIL MUNDOS
## DOCUMENTO MESTRE DE EXPORTAÇÃO DE CONTEXTO
### PARTE 4 DE 5 — SISTEMAS, INTERFACE E CRONOGRAMA

**Data de referência:** 28/11/2026

---

# 9. SISTEMAS DO JOGO

## 9.1. Arquitetura geral

O projeto utiliza:

| Camada | Tecnologia |
|---|---|
| Cliente | Godot 4.7.2 |
| Linguagem | GDScript |
| Backend | Supabase |
| Comunicação em tempo real | Supabase Realtime/WebSocket |
| Banco de dados | PostgreSQL do Supabase |
| Procedimentos remotos | Supabase RPC |
| Cliente de PC | Executável Godot |
| Cliente Android | APK |

A arquitetura já possui sistemas de personagem, combate, efeitos, comunicação multiplayer, recompensas e validação de ações.

O levantamento técnico de 22/11/2026 foi feito sobre o código existente, mas não substitui auditoria atualizada.

## 9.2. Sistema de personagens

O projeto possui:
- Personagens humanoides.
- Oito raças.
- Esqueleto oficial de 65 ossos.
- 28 animações oficiais.
- Ajustes raciais de postura.
- Ajustes de mãos e pés.
- Direção de olhar.
- Gestos mágicos.
- Ajuste de escala para anões.

Arquivo central identificado:

`cliente-godot/scripts/character.gd`

O caminho relativo foi informado no contexto como `scripts/character.gd`.

O Claude relatou que o script:
- Carrega os arquivos de animação.
- Redireciona tracks para `Armature/Skeleton3D`.
- Remove referências a ossos inexistentes.
- Ajusta a escala do quadril para anões.
- Configura animações em loop quando necessário.
- Mantém cache de uma `AnimationLibrary` por corpo.

Funções mencionadas:
- `_clips()`.
- `play(n, speed)`.
- `action(n)`.

Não há documentação integral das assinaturas ou dos demais métodos.

## 9.3. Sistema de animação

### Estrutura existente reportada

Arquivos:
- `assets/chars/anims_a.glb`.
- `assets/chars/anims_b.glb`.

Total reportado: 28 animações.

O sistema utiliza o padrão universal humanoide Quaternius.

### Recursos complementares

Foram identificados:
- `postura_raca.gd`.
- `postura_ereta.gd`.
- `maos_naturais.gd`.
- `punho.gd`.
- `pes_chao.gd`.
- `olhar_tiro.gd`.
- `gesto_magico.gd`.

### Pendência

Adicionar animações específicas para armas e ações ainda não cobertas, mantendo os recursos oficiais.

Foi proposta a criação de `anims_c.glb`, mas sua implementação não está confirmada.

## 9.4. Sistema de combate

Arquivo central identificado:

`scripts/combat.gd`

Tamanho reportado em 22/11/2026: aproximadamente 1.413 linhas.

O Claude identificou:
- Criação de monstros.
- Simulação de monstros.
- Seleção de alvo.
- Dano.
- Ataques contra monstros.
- Impactos.
- Habilidades.
- Canalização de habilidades.
- Execução de habilidades.
- Morte.
- Revivificação.
- Recompensas.
- Divisão de recompensas em grupo.

Funções citadas:
- `_spawn`.
- `_mob_tick`.
- `_damage`.
- `_hit_mob`.
- `_impacto`.
- `use_skill`.
- `_iniciar_conj`.
- `_executar`.
- `_die`.
- `_revive`.
- `_reward`.

### Situação

O sistema de combate PvE possui implementação existente, mas sua segurança e robustez precisam ser validadas.

Não há comprovação de que todo o sistema esteja preparado para combate multiplayer simultâneo.

## 9.5. Sistema PvE

O combate contra monstros é uma funcionalidade existente.

O levantamento indica:
- Monstros criados e simulados pelo cliente.
- Seleção de alvo.
- Processamento de dano.
- Animações de ataque.
- Efeitos de impacto.
- Morte e reaparecimento.
- Recompensas processadas por RPC.

A arquitetura atual ainda precisa evoluir para validar no servidor os eventos relevantes de combate.

### Risco identificado

Se o cliente puder declarar livremente que matou uma criatura, pode tentar solicitar recompensas repetidas.

Esse problema foi identificado no levantamento de 22/11.

A proposta de correção foi encaminhada ao PEDIDO-CLAUDE nº 004, que ainda aparece como aguardando autorização e retorno.

## 9.6. Sistema PvP

**Situação em 22/11/2026: não implementado.**

O Claude confirmou que:
- O Realtime sincronizava posição.
- O Realtime sincronizava grupos.
- Havia presença de jogadores.
- Não havia dano entre jogadores.
- Não havia sistema funcional de combate PvP.

### Proposta técnica

Criar uma RPC server-authoritative:

`game_pvp_hit(p_char, p_alvo, p_skill)`

A proposta prevê:
1. Validar o atacante.
2. Validar o alvo.
3. Verificar distância.
4. Verificar zona segura.
5. Validar cooldown.
6. Controlar frequência de ataques.
7. Calcular dano com base nos atributos.
8. Atualizar HP do alvo.
9. Transmitir o evento de combate pelo Realtime.
10. Exibir animação e reação no cliente.

O cliente deve apresentar os efeitos visuais, mas não decidir sozinho o dano real.

### Riscos apontados

- Latência estimada de 100 a 300 ms.
- Ataques simultâneos.
- Morte simultânea de jogadores.
- Posições desatualizadas.
- Necessidade de salvar posição com maior frequência durante PvP.
- Necessidade de proteção transacional por alvo.

### Testes previstos

- Dois clientes de teste.
- Ataques simultâneos.
- Tentativas fora de alcance.
- Tentativas em cidades.
- Cooldowns.
- Desconexões de 10 e 60 segundos.
- Sincronização de HP.
- Reações e animações.
- Regressão completa.

**Não considerar PvP implementado até existir retorno de execução e evidência.**

## 9.7. Sistema PK

Não há documentação suficiente nesta transferência para confirmar a implementação do sistema PK.

Permanecem sem definição:
- Pontuação de PK.
- Penalidades.
- Sistema de karma.
- Regras de agressão.
- Proteção de jogadores iniciantes.
- Zonas de combate livre.
- Perda de itens.
- Consequências de morte.
- Regras de proteção em cidades.
- Sistema de recompensas por PvP.

A existência de propostas de PvP não comprova a existência de PK.

## 9.8. Sistema de habilidades

O código existente possui:
- `use_skill`.
- `_iniciar_conj`.
- `_executar`.
- Integração com animações mágicas.
- Integração com efeitos visuais.
- Habilidades de chefes em `habilidades_chefe.gd`.
- Gestos mágicos em `gesto_magico.gd`.

Não há documentação integral das habilidades por classe.

Permanecem pendentes:
- Catálogo completo.
- Nomes.
- Descrições.
- Custos de mana.
- Cooldowns.
- Dano.
- Escalonamento por atributos.
- Requisitos de nível.
- Requisitos de arma.
- Elementos.
- Efeitos de controle.
- Habilidades de grupo.
- Habilidades raciais.
- Habilidades de chefe.

## 9.9. Sistema de party/grupo

O levantamento do Claude identificou divisão de recompensas em grupo.

O processamento de recompensas considera divisão de XP, aurum e itens, conforme a lógica existente.

Não há documentação suficiente para confirmar todos os recursos de party.

Permanecem pendentes:
- Criação de grupo.
- Convites.
- Aceitação e rejeição.
- Expulsão.
- Liderança.
- Transferência de liderança.
- Limite de jogadores.
- Distribuição de loot.
- Distribuição de XP.
- Compartilhamento de missões.
- Interface de grupo.
- Regras de distância.
- Regras para jogadores desconectados.

## 9.10. Sistema de clãs

Não há confirmação documental suficiente sobre implementação funcional de clãs.

Permanecem sem definição ou validação:
- Criação de clã.
- Nome e emblema.
- Níveis de clã.
- Hierarquia.
- Convites.
- Cargos.
- Alianças.
- Guerras.
- Territórios.
- Armazém.
- Contribuição.
- Benefícios.
- Interface.

## 9.11. Sistema de castelos e cercos

Castelos fazem parte do escopo de mundo e de funcionalidades discutidas, mas o contexto disponível não confirma um sistema de cerco implementado.

Não há especificação final para:
- Posse.
- Defesa.
- Ataque.
- Inscrição.
- Calendário.
- Regras de vitória.
- Recompensas.
- Impostos.
- NPCs.
- Alianças.
- Participação de clãs.
- Tempo de proteção.
- Reconquista.

Tratar como pendência até recuperar a documentação e auditar o código.

## 9.12. Sistema de pets

Não há confirmação de implementação ou especificação final de pets.

Pontos pendentes:
- Tipos de pets.
- Obtenção.
- Evolução.
- Alimentação.
- Atributos.
- Habilidades.
- Equipamentos.
- Montaria ou acompanhamento.
- Limites.
- Interface.
- Regras de combate.
- Monetização.

## 9.13. Sistema de montarias

Não há confirmação de implementação ou especificação final de montarias.

Pontos pendentes:
- Modelos.
- Tipos.
- Velocidade.
- Animações.
- Restrições raciais.
- Aquisição.
- Evolução.
- Equipamentos.
- Combate montado.
- Voo ou planar.
- Interface.
- Monetização.

A capacidade de planar dos Dragonitas é um conceito racial e não comprova a existência de um sistema de montarias.

---

# 10. EQUIPAMENTOS E PROGRESSÃO

## 10.1. Graus de equipamento

O projeto utiliza uma progressão de equipamentos por graus.

A documentação disponível cita:
- NG.
- D.
- C.
- B.
- A.
- S.
- S80.
- S84.
- SS.

Há referências adicionais:
- D15 — SS.
- D24 — Carmesim/Plasma.
- D25 — estrutura de armas.

A nomenclatura completa, os requisitos de nível e a ordem definitiva devem ser recuperados dos documentos originais.

## 10.2. Sets

Há discussão sobre sets e equipamentos de diferentes graus.

Não há catálogo completo nesta transferência.

Permanecem pendentes:
- Nome dos sets.
- Aparência.
- Raças compatíveis.
- Nível.
- Grau.
- Defesa.
- Resistências.
- Bônus de conjunto.
- Peso.
- Requisitos.
- Materiais.
- Receitas.
- Preços.

## 10.3. Armas

O projeto contempla diferentes famílias de armas.

Foram identificadas como famílias de interesse:
- Espadas.
- Armas de duas mãos.
- Machados.
- Martelos.
- Lanças.
- Arcos.
- Adagas.
- Armas duplas.
- Punhos e garras.
- Escudos.
- Armas mágicas.

A estrutura D25 mencionou três formas por faixa de grau e itens únicos.

Também há referência a uma estrutura W1–W4 aprovada em princípio.

Não há informação suficiente para reconstruir o catálogo completo de modelos, nomes e atributos.

## 10.4. Porte de armas e posições

O projeto possui sistema de posicionamento de armas no corpo do personagem.

Foram discutidas configurações:
- Ao lado do corpo.
- Nas costas/peito, conforme tipo de arma.
- Posição específica por raça.
- Posição específica por família de arma.

Histórico de 16/11:
- 29 de 54 configurações reportadas como aprovadas.

Não há comprovação posterior das 54 configurações completas.

## 10.5. Escudos

Foi reportada uma regra de visibilidade:
- Com escudo equipado, a arma longa armazenada fica oculta.
- Ao retirar o escudo, a arma volta a aparecer.

Teste anterior reportado:
- 100 alternâncias sem falhas.

Esse teste não comprova a homologação de todas as combinações de armas, raças e armaduras.

## 10.6. Encantamento

Escala visual de encantamento registrada:

| Encantamento | Aparência |
|---:|---|
| +4 | Azul aço |
| +7 | Turquesa |
| +10 | Âmbar |
| +13 | Violeta |
| +16 | Branco-dourado |

Também existe referência a aura heroica.

Não há documentação completa nesta transferência para:
- Taxas de sucesso.
- Custos.
- Proteção contra falha.
- Destruição.
- Redução de nível.
- Materiais.
- Limites por item.
- Efeitos sobre atributos.
- Balanceamento econômico.

## 10.7. Craft

Não há documentação suficiente para afirmar que o sistema de craft esteja implementado.

Permanecem pendentes:
- Profissões.
- Receitas.
- Materiais.
- Níveis de profissão.
- Ferramentas.
- Bancadas.
- Probabilidade de sucesso.
- Itens raros.
- Equipamentos fabricáveis.
- Mercado de materiais.
- Interface.

---

# 11. ECONOMIA, MOEDAS E LOJA

## 11.1. Moeda

O nome `aurum` aparece no sistema de recompensas.

O Claude identificou processamento de aurum por RPC.

Não há documentação completa de:
- Valor inicial.
- Limites.
- Fontes de obtenção.
- Consumo.
- Inflação.
- Transferência entre jogadores.
- Impostos.
- Conversão.
- Moeda premium.

## 11.2. Recompensas

O sistema de recompensa reportado contempla:
- XP.
- Aurum.
- Itens.
- Divisão em grupo.

O processamento utiliza:
- `game_kill4`, associado à produção.
- `game_kill5`, associado ao teste.

A segurança das recompensas é uma pendência importante.

## 11.3. Loja NPC

Não há documentação suficiente para confirmar todos os recursos da loja NPC.

Permanecem pendentes:
- Categorias.
- Compra.
- Venda.
- Recompra.
- Preços.
- Limites.
- Estoque.
- Itens por região.
- Interface.

## 11.4. Mercado entre jogadores

Não há confirmação de sistema de mercado implementado.

Permanecem pendentes:
- Loja pessoal.
- Leilão.
- Taxas.
- Limites de anúncios.
- Expiração.
- Pesquisa.
- Filtros.
- Histórico.
- Segurança contra duplicação.
- Transferência de itens.

## 11.5. Monetização

Não há modelo de monetização aprovado ou documentado integralmente.

Não afirmar que existe:
- Loja premium.
- Cash shop.
- VIP.
- Assinatura.
- Passe de temporada.
- Compra de aurum.
- Itens pagos.
- Cosméticos pagos.
- Publicidade.

A diretriz operacional atual é não contratar serviços, créditos ou assinaturas para desenvolver o jogo sem autorização.

Qualquer futura monetização deve ser apresentada a Robson para decisão.

---

# 12. EFEITOS VISUAIS

## 12.1. Biblioteca atual

Arquivo identificado:

`scripts/fx.gd`

O Claude informou que a biblioteca possui aproximadamente 30 funções reutilizáveis e é utilizada 42 vezes em `combat.gd`.

Funções e categorias mencionadas:
- Burst.
- Bolt.
- Magic.
- Arrow.
- Bright arrow.
- Aura.
- Magic circle.
- Slash.
- Slash X.
- Column.
- Lightning.
- Zone.
- Shockwave.
- Rain.
- Thorns.
- Reaction.
- Flare.
- Fire.
- Dust.

## 12.2. Tecnologias e otimização

O levantamento identificou:
- `CPUParticles3D`.
- Materiais armazenados em cache.
- Dicionário de elementos `ELEM`.
- Controle global `FX.amount`.
- Shaders reutilizados.
- Controle de qualidade.

Os shaders identificados incluem:
- Slash.
- Column.
- Shockwave.

O projeto não adicionava luzes dinâmicas de combate segundo o levantamento.

## 12.3. Elementos

Nove elementos registrados:

1. Fogo.
2. Gelo.
3. Água.
4. Luz.
5. Sombra.
6. Natureza.
7. Terra.
8. Vento.
9. Raio.

## 12.4. Famílias de efeitos de armas

O Claude propôs organizar os efeitos em seis famílias visuais:

1. Corte.
2. Perfuração.
3. Impacto pesado.
4. Projétil.
5. Magia.
6. Escudo.

A proposta utiliza uma matriz:

`EFEITOS[família_arma][elemento]`

Cada combinação poderia possuir:
- Lançamento.
- Trajeto.
- Impacto.
- Reação.

A matriz é uma proposta de organização, não uma implementação confirmada.

## 12.5. Lacunas de efeitos

Foram identificadas necessidades específicas:
- Rastro de lança.
- Peso visual de machado e martelo.
- Bloqueio de escudo.
- Disparo carregado de arco.

## 12.6. Orçamento de efeitos

Diretrizes registradas:
- Reutilizar shaders e texturas.
- Evitar novas luzes dinâmicas.
- Limitar partículas.
- Reduzir efeitos em qualidade baixa.
- Medir cenas com vários personagens e habilidades simultâneas.

O Claude propôs:
- Teto de 1.500 partículas simultâneas.
- `FX.amount = 0,5` em qualidade baixa.

Esses valores ainda precisam de benchmark e aprovação.

## 12.7. Benchmark necessário

Criar uma cena de teste com:
- 20 personagens.
- Habilidades sendo lançadas em ciclo.
- Efeitos de diferentes famílias.
- Efeitos dos nove elementos.
- Medição de FPS médio.
- Medição de 1% low.
- Qualidade normal.
- Qualidade baixa.
- Teste no PC.
- Teste no Android.

Não existe benchmark confirmado com 20 personagens em combate simultâneo e efeitos completos.

---

# 13. INTERFACE

## 13.1. Situação documental

O contexto disponível não contém a especificação integral da interface do usuário.

Não é possível afirmar que todas as janelas solicitadas já foram implementadas.

O cliente possui executáveis de PC e Android reportados na versão v29.

A existência desses executáveis não comprova que a interface esteja homologada.

## 13.2. HUD

Não há documentação suficiente para reconstruir exatamente:
- Layout.
- Barra de HP.
- Barra de MP.
- Barra de XP.
- Barra de habilidades.
- Indicadores de alvo.
- Minimapa.
- Indicadores de grupo.
- Indicadores de clã.
- Buffs e debuffs.
- Indicadores de missão.
- Atalhos.
- Controles móveis.

Esses itens devem ser recuperados dos documentos visuais e do projeto Godot.

## 13.3. Janelas

Não há lista completa e confirmada de janelas.

As áreas que precisam ser auditadas incluem:
- Personagem.
- Inventário.
- Equipamentos.
- Habilidades.
- Missões.
- Party.
- Clã.
- Mapa.
- Loja.
- Craft.
- Configurações.
- Chat.
- Interface de NPC.
- Interface de montarias.
- Interface de pets.

A listagem é um roteiro de auditoria, não uma afirmação de que todas essas janelas já existam.

## 13.4. Ícones

Não há catálogo completo de ícones no contexto disponível.

Permanecem pendentes:
- Padrão visual.
- Dimensões.
- Estados.
- Raridades.
- Categorias.
- Ícones de atributos.
- Ícones de habilidades.
- Ícones de elementos.
- Ícones de equipamentos.
- Ícones de status.

## 13.5. Lojas e telas comerciais

Não há documentação integral das telas de loja.

Permanecem pendentes:
- Layout.
- Categorias.
- Filtros.
- Pré-visualização de itens.
- Preços.
- Confirmação de compra.
- Histórico.
- Venda.
- Interface de moeda.

## 13.6. Interface PC e Android

O projeto possui executáveis reportados para PC e Android.

O sistema de entrada móvel foi identificado em:

`scripts/toque.gd`

O Claude informou que PC e celular utilizam o mesmo sistema central de combate, `combat.gd`.

O controle móvel precisa ser validado em:
- Toque.
- Seleção de alvo.
- Ataque.
- Habilidades.
- Movimento.
- Interface de grupo.
- Inventário.
- Resolução.
- Orientação.
- Escala de HUD.
- Desempenho.

---

# 14. CRONOGRAMA E HISTÓRICO DE ENTREGAS

## 14.1. Referências de versão

### Versão v29

Estado histórico informado em 28/11/2026:

| Item | Informação |
|---|---|
| Versão | v29 |
| Branch | `base-teste` |
| Commit | `08c1c25` |
| Regressões | 0 falhas reportadas |
| Cliente PC | Executável reportado |
| Cliente Android | APK reportado |
| APK | Assinatura reportada |
| Publicação | Não autorizada |

A versão v29 é a referência histórica mais recente disponível nesta transferência.

Ainda é necessário executar a auditoria de continuidade para confirmar se continua sendo a base atual.

## 14.2. Benchmark v29

| Condição | Resultado |
|---|---:|
| 1 personagem | 120 FPS |
| 20 personagens | 85 FPS |
| 40 personagens | 64 FPS |
| 40 personagens — 1% low | 37 FPS |

O teste foi reportado em máquina com Intel UHD.

Não comprova desempenho do combate completo.

## 14.3. Histórico anterior

Em 16/11/2026, foram reportados:
- Protótipos V3 na branch `v3-prototipos`.
- Base `c9a520a`.
- Commit `c8a1f11`.
- `main` em `29d9507`.
- 29 de 54 configurações de porte de armas aprovadas.

Essas informações são históricas e foram posteriormente sucedidas pela referência v29 em `base-teste`.

Não utilizar os commits antigos como estado atual sem auditoria.

## 14.4. RETORNO-CLAUDE nº 001 — Animações

**Data:** 22/11/2026.

Natureza: levantamento de leitura, sem implementação.

Principais resultados:
- Esqueleto de 65 ossos compatível em nomenclatura com Quaternius.
- 28 animações oficiais.
- Dois arquivos GLB.
- Identificação de modificadores raciais.
- Identificação de lacunas de animação.
- Proposta de novo arquivo de animações.

Resultado:
- Nenhuma alteração implementada.
- Nenhum download realizado.
- Regressão zero falhas reportadas.

## 14.5. RETORNO-CLAUDE nº 002 — Combate, segurança e rede

**Data:** 22/11/2026.

Natureza: levantamento de leitura, sem implementação.

Principais resultados:
- Análise de `scripts/combat.gd`.
- Análise de `scripts/net.gd`.
- Identificação do fluxo de recompensas.
- Identificação de vulnerabilidade a recompensas repetidas.
- Confirmação de ausência de PvP.
- Proposta de validação server-authoritative.
- Identificação de testes necessários.

Resultado:
- Nenhuma implementação confirmada.
- Regressão zero falhas reportadas.

## 14.6. RETORNO-CLAUDE nº 003 — Efeitos visuais

**Data:** 22/11/2026.

Natureza: levantamento de leitura, sem implementação.

Principais resultados:
- Biblioteca `scripts/fx.gd`.
- Aproximadamente 30 funções.
- 42 usos em `combat.gd`.
- Nove elementos.
- Reutilização de materiais e shaders.
- Identificação de lacunas por família de arma.
- Necessidade de benchmark com combate simultâneo.

Resultado:
- Nenhum benchmark novo confirmado.
- Nenhuma alteração confirmada.
- Regressão zero falhas reportadas.

## 14.7. PEDIDO-CLAUDE nº 004 — Correção da validação de abates

**Data de preparação:** antes de 28/11/2026.

Natureza: solicitação de implementação preparada, ainda sem autorização registrada.

Objetivo:
- Corrigir a repetição de recompensas por abates declarados pelo cliente.
- Trabalhar exclusivamente no Supabase de testes.
- Não modificar produção.
- Não implementar PvP nesta tarefa.
- Não alterar o sistema de geração de monstros.

Escopo técnico proposto:
1. Intervalo mínimo entre abates por personagem.
2. Limite de abates por janela de 60 segundos, ajustado por nível.
3. Preservação de AoE legítimo.
4. Proteção contra concorrência.
5. Registro de eventos suspeitos em `game.alertas`.
6. Preservação de XP, aurum, itens, divisão de grupo, região, distância e regras de chefe.

Testes exigidos:
- `d39_teste_online.sh`.
- Requisições repetidas abaixo e acima do intervalo.
- AoE legítimo.
- Concorrência.
- Limite de 60 segundos.
- Conferência das recompensas.
- Regressões.

Prazo original registrado: 25/11/2026.

**Situação em 28/11:** aguardando autorização e retorno de execução.

Não presumir que foi autorizado ou executado.

## 14.8. PEDIDO-CLAUDE nº 005 — Auditoria de continuidade

**Data de preparação:** 28/11/2026.

Natureza: pedido de leitura, sem alteração de arquivos.

Objetivo:
- Verificar branch e commit atuais.
- Confirmar se v29/`08c1c25` continua como referência.
- Identificar commits e alterações posteriores.
- Verificar o estado do PEDIDO-CLAUDE nº 004.
- Confirmar se as animações Quaternius foram implementadas.
- Verificar alterações em `combat.gd`, `net.gd`, `fx.gd` e assets de animação.
- Verificar estado do Supabase de testes.
- Confirmar preservação de `main` e produção.
- Conferir regressões.
- Identificar divergências entre relatórios e estado real.
- Apresentar sistemas implementados, pendentes, riscos e recomendação.

Restrições:
- Somente leitura.
- Não alterar arquivos.
- Não fazer commits.
- Não modificar banco de dados.
- Não tocar em produção.

Prazo solicitado: 29/11/2026.

**Situação:** aguardando autorização expressa de Robson. Não há retorno posterior registrado nesta transferência.

## 14.9. Cronograma proposto de recuperação

A meta inicial de 04/12 foi considerada irrealista após a ampliação do escopo.

Robson decidiu incluir:
- PvE e PvP juntos no primeiro teste.
- Todas as oito raças.
- Todos os elementos.
- Todos os efeitos e classes.
- Avaliação do caminho de animação.

O gerente apresentou como alternativa uma entrega candidata em 18/12/2026, com reserva de correções em 21 e 22/12.

Esse cronograma foi uma proposta condicionada à auditoria e à viabilidade técnica.

### Distribuição de atividades proposta

| Data | Atividade planejada |
|---|---|
| 23–24/11 | Diagnóstico |
| 25/11 | Análise dos retornos |
| 26/11 | Animações humano |
| 27/11 | Animações elfo |
| 28/11 | Revisão visual |
| 30/11 | Demais seis raças |
| 01/12 | Validação |
| 02/12 | Correção do limite de recompensas |
| 03/12 | Testes de segurança do PvP |
| 04/12 | PvE |
| 07/12 | PvP |
| 08/12 | Sincronização |
| 09/12 | Efeitos por família de arma |
| 10/12 | Efeitos elementais |
| 12/12 | Integração |
| 14–15/12 | Otimização PC e Android |
| 16/12 | Testes integrados |
| 17/12 | Regressões e correções |
| 18/12 | Entrega candidata à avaliação |
| 21–22/12 | Reserva para correções e avaliação |

**Atenção:** a tabela representa planejamento histórico, não comprovação de execução. As datas de novembro já passaram na referência deste documento. A auditoria atual deve identificar o que realmente foi concluído, atrasado ou ainda não iniciado.

## 14.10. Motivos de atraso e riscos de prazo

Motivos conhecidos:
1. O escopo inicial foi ampliado.
2. PvP passou a integrar o primeiro teste.
3. Todas as raças foram incluídas.
4. Todos os elementos e efeitos foram incluídos.
5. A correção de segurança das recompensas passou a ser prioridade.
6. O desempenho precisa ser medido com combate e efeitos simultâneos.
7. A máquina de referência possui apenas Intel UHD.
8. A integração das animações precisa preservar o esqueleto oficial.
9. A implementação de PvP exige autoridade do servidor.
10. Não existe comprovação de execução do PEDIDO-CLAUDE nº 004.
11. Não existe retorno da auditoria PEDIDO-CLAUDE nº 005 nesta transferência.

## 14.11. Critério para declarar uma fase entregue

Uma fase somente pode ser considerada entregue quando houver:
- Código implementado.
- Arquivos identificados.
- Testes executados.
- Regressão sem falhas.
- Evidências.
- Testes PC e Android quando aplicáveis.
- Segurança validada.
- Desempenho medido.
- Relatório do Claude.
- Parecer do ChatGPT.
- Decisão de Robson.

Entrega técnica, candidata à avaliação e homologação são estados diferentes.

---

**FIM DA PARTE 4 DE 5.**

A próxima e última parte deve começar na seção 15:

- PARTE 5: Pendências completas e prioridades.
- Problemas conhecidos.
- Arquivos, repositórios, serviços, contas e prompts.
- Divergências entre Robson, ChatGPT e Claude.
- Estado final de coordenação e instruções para continuidade.