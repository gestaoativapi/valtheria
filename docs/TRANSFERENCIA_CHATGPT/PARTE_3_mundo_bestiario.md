# VALTHERIA — A ÁRVORE DOS MIL MUNDOS
## DOCUMENTO MESTRE DE EXPORTAÇÃO DE CONTEXTO
### PARTE 3 DE 5 — MUNDO, REGIÕES, CIDADES, VILAS E BESTIÁRIO

**Data de referência:** 28/11/2026

---

# 6. MUNDO

## 6.1. Estrutura geral do mundo

Valtheria foi concebido como um mundo 3D de fantasia, com regiões, cidades, vilas raciais, pontos de interesse, áreas naturais e zonas de exploração.

A estrutura geográfica anteriormente registrada inclui:

| Característica | Informação registrada |
|---|---|
| Dimensão geral do mundo | 3 km × 3 km |
| Grade de altura | 1.501 × 1.501 |
| Espaçamento da grade | 2 metros |
| Organização territorial | Blocos de 100 metros |
| LOD próximo | 300 metros |
| LOD distante | 1.200 metros |
| Cidades | 15 |
| Pontos de interesse/landmarks | 23 |
| Vilas raciais | 8 |
| Ciclo de ambiente | Dia e noite |
| Clima | Chuva |
| Carregamento | Streaming |

Esses números são referências históricas do projeto. A confirmação do estado atual de cada sistema depende da auditoria do repositório.

## 6.2. Terreno e organização espacial

A estrutura registrada utiliza uma grade de elevação de 1.501 × 1.501 pontos, com espaçamento de 2 metros.

A dimensão de 3 km × 3 km é compatível com essa estrutura de amostragem.

O mundo foi organizado em blocos de 100 metros, permitindo divisão e carregamento de partes do cenário.

A arquitetura também considera níveis de detalhe:

- LOD próximo: 300 metros.
- LOD distante: 1.200 metros.

A finalidade é reduzir o custo de renderização e processamento de elementos que estejam distantes do jogador.

Não há, nesta transferência, informação suficiente para confirmar:
- Quantidade de blocos efetivamente gerados.
- Quantidade de blocos simultaneamente carregados.
- Algoritmo de geração do terreno.
- Algoritmo de transição entre LODs.
- Tratamento de colisão entre níveis.
- Sistema de streaming em multiplayer.
- Limites definitivos de cada região.
- Coordenadas completas das cidades e vilas.

## 6.3. Ambiente e clima

Foram registrados os seguintes elementos ambientais:

1. Ciclo de dia e noite.
2. Chuva.
3. Diferentes regiões e biomas.
4. Streaming de cenário.
5. LOD para gerenciamento de distância.
6. Direção visual de fantasia semi-realista.

Não há documentação suficiente nesta transferência para identificar:
- Duração exata do ciclo diário.
- Horários de nascer e pôr do sol.
- Quantidade de tipos de clima.
- Probabilidade de chuva.
- Efeitos climáticos por região.
- Influência do clima sobre combate ou atributos.
- Sistema de estações.
- Sistema de vento.
- Sistema de temperatura.
- Efeitos climáticos sobre monstros.

Esses pontos permanecem pendentes de recuperação documental.

## 6.4. Regiões

A estrutura regional completa não está disponível nesta exportação.

Existem nomes de localidades que permitem identificar algumas áreas temáticas:

- Sylvar.
- Pedra Alta.
- Cidadela Rubra.
- Umbraval.
- Clã das Presas.
- Fortaleza Glacial.
- Pico do Dragão.

Também há uma vila humana.

Essas localidades estão associadas às oito vilas raciais, mas não há informação suficiente para afirmar que cada uma corresponde a uma região geográfica independente.

A relação de regiões, fronteiras, distâncias, níveis recomendados e conexões entre áreas precisa ser recuperada do mapa e dos arquivos do jogo.

## 6.5. Oito vilas raciais

A estrutura registrada possui oito vilas:

| Nº | Vila | Associação racial |
|---:|---|---|
| 1 | Vila Humana | Humanos |
| 2 | Sylvar | Elfos |
| 3 | Umbraval | Elfos Negros |
| 4 | Cidadela Rubra | Orcs e distrito Goblin |
| 5 | Fortaleza Glacial | Gigantes de Gelo |
| 6 | Pedra Alta | Anões |
| 7 | Clã das Presas | Homens-Fera |
| 8 | Pico do Dragão | Dragonitas |

A associação acima segue a estrutura racial e os nomes de localidades registrados no histórico.

Não há confirmação suficiente para definir a posição geográfica exata, coordenadas, tamanho ou conexão entre todas as vilas.

### 6.5.1. Vila Humana

Nome registrado: Vila Humana.

Raça associada: Humanos.

Não há informação completa sobre:
- Arquitetura.
- Materiais.
- Personagens importantes.
- Comércio.
- NPCs.
- História.
- Chefes locais.
- Missões.
- Coordenadas.

### 6.5.2. Sylvar

Nome registrado: Sylvar.

Raça associada: Elfos.

Não há informação completa sobre:
- Arquitetura.
- Vegetação.
- Relação com florestas.
- NPCs.
- História.
- Comércio.
- Missões.
- Chefes.
- Coordenadas.

A associação temática com natureza ou floresta não deve ser tratada como especificação final sem consultar a documentação visual original.

### 6.5.3. Umbraval

Nome registrado: Umbraval.

Raça associada: Elfos Negros.

Há registro de documento específico MESA-018.1 sobre Umbraval.

Não há conteúdo integral desse documento disponível nesta transferência.

Permanecem pendentes:
- Arquitetura.
- Paleta de cores.
- Iluminação.
- Organização urbana.
- História.
- NPCs.
- Comércio.
- Missões.
- Coordenadas.

### 6.5.4. Cidadela Rubra

Nome registrado: Cidadela Rubra.

Raça associada: Orcs.

Possui distrito Goblin.

Decisão expressa:
- Goblins não constituem uma nona raça jogável.
- Devem possuir um distrito próprio dentro da Cidadela Rubra.

Há referência a documento MESA-018 sobre a vila Orc/Goblin.

Não há conteúdo integral suficiente para recuperar:
- Planta urbana.
- Edificações.
- Arquitetura.
- Hierarquia política.
- NPCs.
- História.
- Comércio.
- Missões.
- Coordenadas.

### 6.5.5. Fortaleza Glacial

Nome registrado: Fortaleza Glacial.

Raça associada: Gigantes de Gelo.

A identidade visual dos Gigantes de Gelo foi descrita como golem facetado com rosto humano.

Não há informação completa sobre:
- Planta da fortaleza.
- Estruturas defensivas.
- Materiais.
- História.
- NPCs.
- Comércio.
- Missões.
- Chefes.
- Coordenadas.

### 6.5.6. Pedra Alta

Nome registrado: Pedra Alta.

Raça associada: Anões.

Existe referência a documento MESA-017 sobre a Vila dos Anões.

Não há conteúdo integral suficiente para recuperar:
- Arquitetura.
- Minas.
- Oficinas.
- Forjas.
- Comércio.
- NPCs.
- História.
- Missões.
- Chefes.
- Coordenadas.

### 6.5.7. Clã das Presas

Nome registrado: Clã das Presas.

Raça associada: Homens-Fera.

A direção visual dos Homens-Fera foi registrada com referências de leão, lobo, tigre, jaguar e urso.

Não há informação suficiente para confirmar:
- Estrutura política do clã.
- Organização tribal.
- Arquitetura.
- Hierarquia.
- NPCs.
- Comércio.
- História.
- Missões.
- Coordenadas.

### 6.5.8. Pico do Dragão

Nome registrado: Pico do Dragão.

Raça associada: Dragonitas.

A raça possui conceito visual de dragão humanoide, com focinho, escamas, cauda, chifres e asas.

Capacidades conceituais:
- Planar.
- Sopro elemental.

Não há informação completa sobre:
- Arquitetura.
- História.
- Organização social.
- NPCs.
- Comércio.
- Missões.
- Chefes.
- Coordenadas.

## 6.6. Cidades

O projeto possui referência a 15 cidades.

Entretanto, o contexto disponível não contém a lista integral de nomes nem as características individuais.

Não é possível afirmar que as oito vilas raciais correspondam a oito das 15 cidades sem consultar o mapa e os arquivos originais.

A relação completa de cidades deve ser recuperada de:
- Arquivos de mundo.
- Arquivos de mapa.
- Dados de localização.
- Registros de NPCs.
- Documentos MESA.
- Documentos de arquitetura.

**Situação:** quantidade histórica conhecida; cadastro nominal e funcional incompleto.

## 6.7. Castelos

O projeto possui referências a castelos como parte do universo e de possíveis sistemas de jogo.

Não há documentação suficiente nesta transferência para afirmar:
- Quantidade de castelos.
- Nomes.
- Localização.
- Proprietários.
- Facções.
- Regras de conquista.
- Calendário de cerco.
- Recompensas.
- NPCs.
- Benefícios econômicos.
- Defesa e ataque.
- Sistema de posse.

A existência de um sistema de castelos implementado também não está comprovada.

## 6.8. Pontos de interesse e landmarks

Há registro de 23 landmarks.

Não há lista nominal completa no contexto disponível.

Não é possível afirmar:
- Nome de cada landmark.
- Coordenadas.
- Região.
- Tipo de construção.
- Função narrativa.
- Função de exploração.
- Existência de chefes associados.
- Se são pontos de missão ou apenas referências visuais.

A lista deve ser extraída do mapa e dos dados do mundo.

## 6.9. Biomas

O projeto possui regiões naturais e ambientais, mas não há uma relação completa e confirmada dos biomas nesta transferência.

Temas visuais associados a algumas localidades podem sugerir ambientes específicos, mas não devem ser convertidos automaticamente em biomas oficiais.

Não estão documentados aqui:
- Nome de cada bioma.
- Área ocupada.
- Vegetação.
- Clima.
- Fauna.
- Flora.
- Recursos naturais.
- Materiais coletáveis.
- Nível recomendado.
- Monstros.
- Chefes.

A definição precisa ser recuperada do mapa, dos assets e da documentação de mundo.

## 6.10. Coordenadas e zonas

O projeto já estabeleceu a necessidade de preservar coordenadas e zonas existentes durante a revisão das vilas.

Não há coordenadas numéricas disponíveis nesta transferência.

O sistema de validação de monstros reportado pelo Claude considera:
- Distância em relação à última posição registrada.
- Região.
- Faixa regional.
- Zona de cidade.
- Ponto de caça de chefe.
- Tempo de respawn.

Essas validações são importantes para segurança e integridade do mundo.

---

# 7. BESTIÁRIO

## 7.1. Situação geral

O projeto possui monstros, chefes e sistemas de combate contra criaturas.

O levantamento técnico de 22/11/2026 confirmou que a lógica de monstros existe em `scripts/combat.gd`.

Entretanto, a relação completa do bestiário, com nomes, modelos, regiões, níveis e atributos, não está disponível nesta transferência.

Não inventar monstros ou distribuir criaturas por regiões sem recuperar os dados reais.

## 7.2. Monstros identificados

### Lobos

O levantamento do Claude utilizou duas mortes de lobos em intervalo de 0,92 segundo como exemplo de problema na validação de recompensas.

Isso confirma a existência de lógica relacionada a lobos no sistema de monstros.

Não há dados suficientes para determinar:
- Nome oficial do tipo.
- Nível.
- Região.
- Modelo.
- Atributos.
- Recompensas.
- Habilidades.
- Comportamento.

### Javali

Há referências históricas:
- D52: Javali original.
- D53: Javali-rei.

Essas identificações indicam conteúdo ou decisões de desenvolvimento sobre um javali e uma variante de chefe.

Não há dados suficientes nesta transferência para confirmar:
- Nome final.
- Modelo aprovado.
- Região.
- Nível.
- Atributos.
- Habilidades.
- Recompensas.
- Estado atual de implementação.

### Javali-rei

O Javali-rei foi registrado como variante de chefe.

Não há documentação suficiente para descrever sua história, aparência, ataques, atributos ou localização.

## 7.3. Chefes

O código possui referência a:
- Pontos de caça de chefes.
- Tempo de respawn de chefe.
- Validação regional.
- Regras de recompensa.

O levantamento do Claude informou que a validação `game_kill4` verifica ponto de caça de chefe e respawn de 290 segundos.

O valor de 290 segundos foi reportado como regra técnica existente no código analisado, e não como regra definitiva de design para todos os chefes.

A relação completa de chefes permanece pendente.

## 7.4. Dados necessários para o cadastro completo de cada criatura

Cada monstro ou chefe deve possuir, no mínimo:

| Campo | Descrição |
|---|---|
| ID | Identificador único |
| Nome | Nome oficial |
| Tipo | Monstro comum, elite, chefe ou chefe mundial |
| Região | Localização geográfica |
| Bioma | Ambiente |
| Nível | Nível recomendado |
| HP | Pontos de vida |
| Ataque | Poder ofensivo |
| Defesa | Resistência |
| Velocidade | Movimento |
| Elemento | Elemento associado |
| Resistências | Resistências elementais |
| Fraquezas | Vulnerabilidades |
| Skills | Habilidades |
| IA | Comportamento |
| Respawn | Tempo de reaparecimento |
| Loot | Itens possíveis |
| XP | Experiência concedida |
| Aurum | Moeda concedida |
| Modelo | Recurso 3D |
| Animações | Clips utilizados |
| Efeitos | FX utilizados |
| Missões | Missões relacionadas |

## 7.5. Inteligência artificial dos monstros

O Claude identificou lógica de simulação local de monstros em `scripts/combat.gd`.

As funções mencionadas incluem:
- `_spawn`.
- `_mob_tick`.
- `_damage`.
- `_hit_mob`.
- `_impacto`.
- `_die`.
- `_revive`.
- `_reward`.

Não há documentação suficiente para afirmar a existência de:
- IA avançada por região.
- Patrulha complexa.
- Formação de grupos.
- Reação a clima.
- Comportamento de fuga.
- Busca por território.
- Cooperação entre monstros.
- Escalonamento de dificuldade.
- IA de chefes com múltiplas fases.

Esses pontos precisam ser verificados no código.

## 7.6. Recompensas de monstros

O levantamento técnico identificou recompensas processadas por RPC.

A estrutura reportada considera:
- Experiência.
- Aurum.
- Itens.
- Divisão de recompensa em grupo.
- Registro de abates.

Foram identificadas as RPCs:
- `game_kill4`: referência associada à produção.
- `game_kill5`: referência associada ao projeto de testes.

A utilização da RPC de produção não autoriza qualquer modificação no ambiente produtivo.

## 7.7. Problema de validação de abates

O levantamento do Claude de 22/11/2026 identificou que duas mortes de lobos em 0,92 segundo poderiam gerar recompensas repetidas.

Causa reportada:
- O cliente pode declarar um abate.
- A validação não possui limite suficiente de frequência por personagem.
- Não há identificador único de criatura gerado pelo servidor e consumido uma única vez.
- Requisições repetidas podem gerar recompensas quando outras validações são satisfeitas.

A proposta de correção foi:
1. Intervalo mínimo por personagem.
2. Limite de abates em janela de 60 segundos, ajustado por nível.
3. Registro de eventos suspeitos em `game.alertas`.
4. Proteção contra concorrência e requisições simultâneas.
5. Em etapa futura, token único de criatura gerado pelo servidor.

O pedido de implementação correspondente foi preparado como PEDIDO-CLAUDE nº 004, mas consta como aguardando autorização e retorno de execução.

---

# 8. PENDÊNCIAS DE DOCUMENTAÇÃO DO MUNDO

Para reconstruir a bíblia geográfica completa, ainda precisam ser recuperados:

1. Mapa integral do mundo.
2. Relação das 15 cidades.
3. Relação das oito vilas e suas coordenadas.
4. Relação das 23 landmarks.
5. Limites e nomes das regiões.
6. Biomas oficiais.
7. Rotas entre regiões.
8. Distribuição de monstros por bioma.
9. Bestiário completo.
10. Relação de chefes.
11. Pontos de caça.
12. Tempos de respawn por criatura.
13. Níveis recomendados por região.
14. Sistema de castelos.
15. Estrutura de NPCs.
16. Comércio regional.
17. Recursos de coleta.
18. Pontos de mineração e coleta.
19. Missões associadas às regiões.
20. Conexão narrativa entre as localidades.

**Regra de preservação:** não criar novas cidades, vilas, regiões, coordenadas ou monstros para preencher lacunas documentais sem primeiro auditar os arquivos existentes e obter aprovação de Robson.

---

**FIM DA PARTE 3 DE 5.**

A próxima parte deve começar na seção 9:

- PARTE 4: Sistemas de jogo, combate, PvP/PK, party, clãs, castelos, pets, montarias, equipamentos, craft, economia, loja, interface e cronograma.
- PARTE 5: Pendências, problemas conhecidos, arquivos, links, prompts e divergências.