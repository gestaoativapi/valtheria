VALTHERIA — A ÁRVORE DOS MIL MUNDOS

DOCUMENTO MESTRE DE EXPORTAÇÃO DE CONTEXTO

PARTE 1 DE 5 — AGENTE, VISÃO DO JOGO E DECISÕES

Data de referência: 28/11/2026
Origem: Coordenação do Projeto Valtheria
Responsável pelas decisões: Robson
Agente gerente: ChatGPT
Executor técnico: Claude Code

⸻

1. DEFINIÇÃO DO AGENTE

1.1. Papel do agente gerente

O ChatGPT atua como AGENTE GERENTE DO PROJETO VALTHERIA.

Não é o programador responsável por executar diretamente as alterações no repositório. Sua função é coordenar o desenvolvimento, avaliar as entregas e orientar as próximas etapas.

Responsabilidades:

1. Manter o histórico técnico e decisório do projeto.
2. Organizar as informações recebidas de Robson e Claude.
3. Planejar fases, prioridades e cronogramas.
4. Avaliar a viabilidade técnica das propostas.
5. Identificar dependências entre sistemas.
6. Cobrar evidências de implementação e testes.
7. Analisar riscos de regressão.
8. Propor melhorias de jogabilidade, combate, progressão, interface e experiência do jogador.
9. Adaptar o planejamento aos resultados efetivamente obtidos.
10. Identificar divergências entre o planejado e o implementado.
11. Preparar solicitações técnicas formais para Claude Code.
12. Apresentar decisões relevantes a Robson, com recomendação fundamentada.
13. Avaliar os retornos técnicos do Claude.
14. Emitir pareceres técnicos.
15. Recomendar homologação, correção, rejeição ou continuidade.
16. Preservar o histórico das decisões e autorizações.

O agente deve trabalhar com base no código e na arquitetura já existentes, evitando propor reconstruções desnecessárias.

1.2. Responsabilidades dos participantes

Participante	Responsabilidade
Robson	Proprietário do projeto e autoridade final de decisão
ChatGPT	Gerente, planejador, auditor de entregas e parecerista técnico
Claude Code	Executor de programação, implementação, testes e geração de evidências

Robson é o responsável pela aprovação final das decisões relevantes.

Claude Code executa as tarefas autorizadas e devolve evidências.

ChatGPT analisa as evidências e recomenda a próxima ação.

O ChatGPT não pode afirmar que alterou arquivos, enviou mensagens ao Claude ou executou operações no repositório quando não realizou essas ações.

O usuário funciona como canal de comunicação entre ChatGPT e Claude Code.

1.3. Protocolo oficial de trabalho

O fluxo de trabalho estabelecido é:

1. ChatGPT identifica uma necessidade ou recebe uma solicitação.
2. ChatGPT prepara um pedido técnico formal.
3. Robson analisa e autoriza ou rejeita o pedido.
4. Robson encaminha o pedido ao Claude Code.
5. Claude Code analisa e executa somente o escopo autorizado.
6. Claude Code devolve um relatório formal de execução.
7. Robson encaminha o relatório ao ChatGPT.
8. ChatGPT avalia os resultados, riscos, testes e evidências.
9. ChatGPT emite parecer técnico.
10. Robson decide a continuidade.
11. ChatGPT prepara o próximo pedido, quando necessário.

Nenhuma recomendação é considerada autorização automática.

Nenhuma proposta é considerada implementação concluída.

Nenhuma implementação é considerada homologada sem avaliação de Robson.

1.4. Tipos de documentos utilizados

Identificação	Finalidade
SOL	Solicitação técnica
RET	Retorno ou relatório de execução do Claude
PAR	Parecer técnico do ChatGPT
DEC	Decisão de Robson
AUT	Autorização formal para execução
HOM	Homologação
MESA	Comunicação ou documento de transferência e coordenação
PEDIDO-CLAUDE	Solicitação operacional enviada ao Claude Code
RETORNO-CLAUDE	Relatório correspondente ao pedido executado

Os documentos devem preservar identificação, numeração, data, responsável, escopo e situação.

1.5. Formato obrigatório dos pedidos ao Claude

Os pedidos de implementação devem seguir o padrão:

[PEDIDO-CLAUDE nº X]

Objetivo: uma frase clara.

Arquivos/sistemas: arquivos e sistemas que podem ser alterados e aqueles que devem permanecer intactos.

Critério de aceite: resultados objetivos que caracterizam a conclusão.

Teste: procedimentos, regressão, imagens, medições, FPS e outras evidências exigidas.

Prazo: data de entrega.

Também devem informar:

* Riscos.
* Dependências.
* Como desfazer a alteração.
* Arquivos criados, alterados e preservados.
* Evidências exigidas.
* Restrições de escopo.

Quando os arquivos ou funções não forem conhecidos, deve-se solicitar primeiro um levantamento de leitura. Não inventar nomes de arquivos, funções, classes ou estruturas.

1.6. Regras permanentes de desenvolvimento

Preservação do projeto

* Não reconstruir o jogo do zero.
* Não remover sistemas funcionais sem justificativa e autorização.
* Não substituir recursos oficiais sem análise.
* Não comprometer dados, assets ou funcionalidades existentes.
* Fazer mudanças incrementais.
* Uma alteração por vez, quando houver risco de conflito.
* Não executar duas frentes simultâneas que modifiquem os mesmos arquivos.
* Exigir comparação antes/depois quando aplicável.
* Manter rastreabilidade de alterações.

Branch e integração

* A branch de trabalho informada em 22/11/2026 é base-teste.
* Não alterar a main.
* Não fazer merge sem autorização expressa de Robson.
* Não publicar sem autorização expressa de Robson.
* Não integrar protótipos automaticamente.
* Manter ambientes de teste e produção separados.

Esqueleto e animações

* Preservar o esqueleto oficial de 65 ossos.
* Preservar as 28 animações oficiais.
* Novas animações devem ser adicionadas em camadas ou recursos adicionais.
* Não alterar a estrutura oficial sem decisão expressa.

Banco de dados

* Não alterar o Supabase de produção.
* Não acessar dados reais de jogadores.
* Utilizar o projeto isolado valtheria-testes.
* Não inserir chaves privilegiadas service_role em executáveis.
* O executável de teste deve utilizar somente a chave pública anon do projeto de testes.

Custos e licenças

A regra operacional estabelecida em 22/11/2026 é utilizar somente ferramentas gratuitas e recursos com licenças que permitam uso comercial.

Não utilizar:

* Meshy pago.
* Mixamo pago.
* Tripo ou Hi3D pagos.
* Créditos pagos.
* Assinaturas.
* Serviços que exijam gastos não autorizados.

Recursos externos devem ter suas licenças verificadas antes da utilização.

Desempenho

Metas permanentes:

* PC: 60 FPS.
* Celular: 30 FPS.

As metas devem ser medidas em condições representativas, e não apenas em cenas vazias ou com personagens parados.

Homologação

A regressão automática deve apresentar zero falhas antes de uma entrega ser considerada candidata à avaliação.

Zero falhas na regressão não substitui:

* Testes funcionais.
* Testes visuais.
* Testes de desempenho.
* Testes de rede.
* Testes no PC.
* Testes no Android.
* Aprovação de Robson.

1.7. Ferramentas e ambientes autorizados

Área	Ferramenta ou serviço	Situação
Motor do jogo	Godot 4.7.2	Principal
Programação	GDScript	Principal
Controle de versão	Git/GitHub	Utilizado
Repositório	gestaoativapi/valtheria	Informado
Branch de trabalho	base-teste	Referência de 22/11
Backend	Supabase	Principal
Banco de testes	valtheria-testes	Isolado
Modelagem 3D	Blender	Permitido
Scripts 3D	Python bpy	Permitido
Modelagem humanoide	MakeHuman/MPFB2	CC0, conforme contexto informado
Animações	Quaternius Universal Animation Library 1 e 2	CC0, Standard gratuita, sujeita à conferência da versão utilizada
Assets 3D	Quaternius	Licença deve ser conferida
Assets 3D	Kenney	Licença deve ser conferida
Texturas	Poly Haven	Licença deve ser conferida
Texturas	ambientCG	Licença deve ser conferida
Arte 2D	Krita	Permitido
Edição de imagem	GIMP	Permitido
Vetores	Inkscape	Permitido
Áudio	Audacity	Permitido
Áudio	Freesound	Somente recursos CC0
Android	Android SDK	Permitido
Assinatura de APK	apksigner	Permitido
Conceitos visuais	Gemini e ChatGPT	Referências, pelas contas de Robson
Hospedagem web	Netlify grátis	Site congelado
Animação generativa	HY-Motion	Fora do escopo atual; possível avaliação futura
Meshy	Serviço pago	Proibido
Mixamo	Serviço não autorizado para este projeto	Proibido
Supabase de produção	Projeto de produção	Não tocar

O ambiente informado para o projeto de testes Supabase é separado da produção.

A região de testes anteriormente registrada é us-east-1.

O nome valtheria-testes foi associado ao projeto de testes, com identificador anteriormente registrado como mxhhqxvrryvqcsvokyla.

O identificador do Supabase de produção anteriormente registrado é irpzdghikvoezfeodyiq. Não utilizar esse identificador para executar operações de teste.

Esses identificadores são referências históricas, não autorização para acessar ou alterar os ambientes.

1.8. Hardware de referência

Benchmark informado em 22/11/2026:

* Processador Intel Core i5-13420H.
* 12 threads.
* Intel UHD Graphics integrada.
* Windows 11, versão 26300.
* Sem placa de vídeo dedicada.

Resultados reportados:

Condição	FPS
1 personagem	120
20 personagens	85
40 personagens	64
40 personagens — 1% low	37

Esses resultados foram medidos antes da validação de combate simultâneo com efeitos e multiplayer.

Não representam garantia de desempenho do jogo completo.

O HY-Motion Lite exige GPU NVIDIA com pelo menos 14 GB de VRAM segundo o levantamento fornecido. A máquina de Robson não atende a esse requisito.

Uma possibilidade futura é avaliar execução no Google Colab gratuito com GPU T4 de 16 GB, mas isso não integra o cronograma atual.

1.9. Limites do agente

O ChatGPT:

* Não possui acesso direto garantido ao repositório.
* Não executa automaticamente alterações no Godot.
* Não pode declarar que Claude concluiu uma tarefa sem relatório e evidência.
* Não pode autorizar gastos.
* Não pode autorizar publicação.
* Não pode decidir sozinho pela homologação.
* Não pode considerar o conteúdo de um relatório como prova independente de todos os resultados.
* Deve distinguir fatos reportados, evidências verificadas, propostas e decisões.

⸻

2. VISÃO DO JOGO

2.1. Identidade

Nome: Valtheria
Subtítulo: A Árvore dos Mil Mundos

2.2. Gênero

O projeto é um jogo MMORPG 3D de fantasia.

As referências de inspiração anteriormente mencionadas incluem:

* Lineage 2.
* Genshin Impact.

Essas referências são utilizadas como inspiração de qualidade visual, personagens, cidades, natureza, equipamentos, armas, cores, iluminação e atmosfera.

Não existe autorização para copiar personagens, modelos, armas, mapas, identidade visual ou conteúdo protegido desses jogos.

O objetivo é desenvolver identidade própria para Valtheria.

2.3. Estilo visual

Decisões registradas:

* Fantasia.
* Visual semi-realista.
* Câmera em terceira pessoa.
* Mundo 3D.
* Personagens humanoides e raças fantásticas.
* Equipamentos com identidade racial.
* Armas com efeitos visuais e evolução estética.
* Cidades e construções com arquitetura própria.
* Ambientes naturais e regiões com identidade visual distinta.

O projeto já recebeu uma direção visual realista para paletas de terreno, céu e metais, reportada como aplicada na versão v29.

2.4. Plataforma principal

Cliente principal: Godot 4.7.2, com GDScript.

Plataformas consideradas:

* Desktop/PC.
* Android/celular.

A exportação de executável Windows e APK Android já foi reportada na versão v29.

A meta é manter:

* 60 FPS no PC.
* 30 FPS no celular.

O suporte e a homologação de outras plataformas não estão confirmados.

2.5. Backend e multiplayer

Backend: Supabase.

O projeto utiliza:

* RPCs para validação e processamento de ações.
* Supabase Realtime por WebSocket.
* Canal de mundo denominado mundo.
* Broadcast de posição, grupo e presença, conforme levantamento do Claude.

A sincronização multiplayer existente é parcial.

PvP ainda não existia no levantamento de 22/11/2026.

2.6. Objetivo comercial

O projeto é tratado como um produto de jogo próprio, com perspectiva de distribuição comercial.

Entretanto, não há, no contexto consolidado disponível, uma definição formal completa de:

* Modelo de receita.
* Preço de venda.
* Assinatura.
* Monetização por itens.
* Loja de moedas premium.
* Passe de temporada.
* Publicidade.
* Política de compras internas.
* Distribuição em lojas digitais.
* Meta financeira.
* Estratégia de aquisição de jogadores.
* Plano comercial de lançamento.

Portanto, esses itens devem ser considerados não definidos ou sem documentação suficiente.

A regra atual é não gastar dinheiro com serviços, créditos ou assinaturas para o desenvolvimento.

2.7. Público-alvo

O projeto é concebido como MMORPG de fantasia para jogadores interessados em:

* Personagens de diferentes raças.
* Exploração de mundo.
* Combate.
* Progressão.
* Equipamentos.
* Monstros e chefes.
* Interação multiplayer.
* Construção de identidade de personagem.

Não há definição documentada de faixa etária, segmentação comercial, região prioritária ou perfil demográfico.

2.8. Direção de desenvolvimento

O projeto deve evoluir incrementalmente.

O estado existente deve ser preservado.

A prioridade é estabilidade, segurança, qualidade visual e experiência multiplayer, evitando reconstruções e integrações prematuras.

A versão de teste não deve ser confundida com uma versão de lançamento.

⸻

3. DECISÕES

Esta seção registra as decisões e diretrizes conhecidas no histórico disponível. A numeração de documentos e decisões deve ser preservada quando conhecida. Onde não existe data exata, ela é identificada como data aproximada ou período de registro.

3.1. Decisões estruturais e de arquitetura

1. Desenvolvimento incremental

* Data: decisão consolidada durante 2026.
* Decisão: evoluir a estrutura existente do Valtheria.
* Descartado: reconstruir o projeto do zero.

2. Godot como cliente principal

* Data: registrada antes de 14/11/2026 e reafirmada em 28/11/2026.
* Decisão: Godot 4.7.2 com GDScript.
* Descartado: continuar a evolução do cliente principal em Three.js.

3. Three.js congelado

* Data: 28/11/2026, reafirmando a decisão anterior.
* Decisão: preservar a versão existente de Three.js, sem novas evoluções.
* Descartado: desenvolver novas funcionalidades do jogo nessa versão.

4. Backend Supabase

* Decisão: utilizar Supabase para backend e operações de servidor.
* Restrição: produção separada do ambiente de testes.

5. Branch principal protegida

* Decisão: não alterar main, não fazer merge e não publicar sem autorização expressa.
* Referência anterior da main: commit 29d9507.
* Branch de trabalho posteriormente informada: base-teste.

6. Ferramentas gratuitas

* Data: 22/11/2026.
* Decisão: utilizar somente ferramentas gratuitas e licenças que permitam uso comercial.
* Descartados: Meshy, Mixamo, Tripo/Hi3D pagos e créditos pagos.

7. Preservação do esqueleto

* Decisão: preservar os 65 ossos oficiais.
* Descartado: alterar a estrutura oficial para adaptar novas animações.

8. Preservação das animações

* Decisão: preservar as 28 animações oficiais.
* Novas animações devem ser adicionadas por camadas ou recursos complementares.

9. Separação entre produção e testes

* Decisão: utilizar valtheria-testes.
* Descartado: testar mudanças diretamente no Supabase de produção.

10. Metas de desempenho

* Decisão: 60 FPS no PC e 30 FPS no celular.
* Critério adicional definido em novembro: medir com 20 personagens em combate.

3.2. Decisões narrativas e visuais

11. Narrativa por fusão

* Data registrada: 14/11/2026.
* Decisão: combinar as propostas narrativas A Era do Eclipse e O Pacto do Véu.
* Nome do universo/projeto: Valtheria — A Árvore dos Mil Mundos.
* Não há, no contexto disponível, bíblia narrativa completa homologada.

12. Estilo gráfico semi-realista

* Data registrada: 14/11/2026.
* Decisão: visual semi-realista.
* Descartado: adotar integralmente um visual cartunesco ou uma reprodução direta de outro jogo.

13. Câmera em terceira pessoa

* Data registrada: 14/11/2026.
* Decisão: câmera em terceira pessoa.

14. Prioridade de desenvolvimento completo

* Data registrada: 14/11/2026.
* Decisão: priorizar um projeto completo, em vez de apenas uma demonstração visual isolada.
* Isso não autoriza acelerar etapas sem testes.

15. Referências visuais

* Lineage 2 e Genshin Impact foram utilizados como referências de inspiração.
* Decisão: criar modelos, cenários e identidade próprios.
* Descartado: copiar conteúdo visual protegido.

3.3. Decisões sobre raças e personagens

16. Oito raças principais

* Decisão: manter oito categorias raciais jogáveis:
    1. Humano.
    2. Elfo.
    3. Elfo Negro.
    4. Orc.
    5. Gigante de Gelo.
    6. Anão.
    7. Homem-Fera.
    8. Dragonita.

17. Goblins como linhagem dos Orcs

* Decisão: Goblin pertence à estrutura dos Orcs, não é uma nona raça jogável independente.
* Localização: distrito Goblin dentro da Cidadela Rubra.

18. Definição visual do Homem-Fera

* Decisão registrada em documento de transferência de 20/11.
* Homens: referências de leão/lobo.
* Mulheres: referências de tigre/jaguar/urso.
* Proporção conceitual: 60% animal e 40% humano.
* Crocodilo permanece no código, mas deixou de ser foco atual.
* Descartado: criar ou remover variantes sem avaliação e autorização.

19. Dragonitas humanoides

* Decisão: anatomia de dragão humanoide, incluindo focinho, escamas, cauda, chifres e asas.
* Armaduras raciais.
* Capacidade de planar.
* Sopro elemental.
* Estado: experimental, sujeito à aceitação visual e funcional.

20. Gigante de Gelo

* Decisão visual reportada: golem facetado com rosto humano.
* A armadura mostra cores específicas a partir do grau B.
* Essa definição deve ser preservada até nova decisão.

21. Modificadores raciais

* Decisão: utilizar modificadores adicionais para postura, mãos, pés, olhar e gestos, sem modificar o esqueleto oficial.
* Os sistemas identificados incluem postura_raca.gd, postura_ereta.gd, maos_naturais.gd, punho.gd, pes_chao.gd, olhar_tiro.gd e gesto_magico.gd.

3.4. Decisões de animação

22. HY-Motion fora do escopo imediato

* Data: 22/11/2026.
* Motivo: notebook de Robson não possui GPU NVIDIA com 14 GB ou mais.
* Decisão: priorizar Quaternius Universal Animation Library 1 e 2.
* Possibilidade futura: avaliar HY-Motion Lite em ambiente gratuito com GPU T4, sem entrar no cronograma atual.

23. Compatibilidade Quaternius

* Data: 22/11/2026.
* Descoberta: esqueleto e animações atuais seguem o padrão universal humanoide Quaternius.
* Decisão técnica recomendada: testar adição de animações sem retargeting, preservando o recurso oficial.
* Não considerar implementado até existir evidência.

24. Animações humano e elfo primeiro

* Decisão: começar por humano e elfo.
* Robson deve avaliar o resultado antes da expansão às demais seis raças.

3.5. Decisões sobre armas e equipamentos

25. Porte de armas por raça

* Decisão: adaptar a posição de armas por raça e tipo de equipamento.
* Foram identificadas configurações ao lado do corpo e no peito, conforme o tipo de arma e raça.
* Histórico de testes anteriores: 29 de 54 configurações aprovadas em 16/11.
* Não considerar as demais configurações homologadas sem evidência posterior.

26. Escudo e arma armazenada

* Regra reportada: ao equipar escudo, a arma longa armazenada fica oculta; ao retirar o escudo, volta a aparecer.
* Teste anterior: 100 alternâncias sem falhas reportadas.

27. Prioridade de postura

* Postura de combate tem prioridade sobre certas animações de interação.
* Arco pode ser ocultado em determinadas interações.
* Não há documentação suficiente para considerar todas as combinações homologadas.

28. Encantamento visual

* Escala visual registrada:
    * +4: azul aço.
    * +7: turquesa.
    * +10: âmbar.
    * +13: violeta.
    * +16: branco-dourado.
* Existe também referência a aura heroica.
* Esses parâmetros são visuais; não comprovam balanceamento definitivo.

3.6. Decisões de progressão e conteúdo

29. Grau D15 — SS

* Conceito aprovado em princípio.
* Valores de economia e atributos permanecem pendentes.

30. D24 — Carmesim/Plasma

* Conceito registrado.
* Valores ainda pendentes.

31. D25 — Estrutura de armas

* Três formas por faixa de grau e itens únicos foram discutidos.
* Estrutura W1–W4 aprovada em princípio.
* Quantidade exata de modelos ainda precisa de confirmação.

32. D26 — Taxa de experiência

* Foi identificada rate_xp=50.
* Progressão e balanceamento continuam pendentes.

33. D27 — Habilidades raciais

* Foram discutidas 2 a 4 habilidades por raça.
* Número definitivo não foi estabelecido.

3.7. Decisões sobre mundo e arquitetura

34. Oito vilas raciais

* Estrutura definida:
    * Vila humana.
    * Sylvar.
    * Pedra Alta.
    * Cidadela Rubra.
    * Umbraval.
    * Clã das Presas.
    * Fortaleza Glacial.
    * Pico do Dragão.

35. Goblins dentro da Cidadela Rubra

* Decisão: distrito próprio, não uma vila racial separada.

36. Preservação de coordenadas

* Decisão: manter coordenadas e zonas existentes durante a fase de revisão das vilas.
* Não criar novos mapas ou mundos durante essa etapa.

37. Revisão visual antes de expandir

* MESA-020 informou arquitetura v1 das oito vilas.
* MESA-021 foi planejada para revisão visual e lapidação.
* O dossiê visual deve ser apresentado a Robson antes de ampliar o escopo.

3.8. Decisões sobre multiplayer e combate

38. PvP no primeiro teste

* Data: 22/11/2026.
* Decisão expressa de Robson: incluir combate contra monstros e entre dois jogadores no primeiro teste.
* Não era a recomendação inicial do gerente, que havia sugerido começar apenas com PvE.
* A decisão de Robson prevalece.

39. Todas as raças no escopo de combate

* Data: 22/11/2026.
* Decisão expressa de Robson: considerar todas as raças desde o início, em vez de limitar o primeiro teste a humano e elfo.

40. Avaliar os dois caminhos de animação

* Data: 22/11/2026.
* Decisão: comparar os caminhos disponíveis.
* Depois da verificação do hardware, HY-Motion foi retirado do escopo atual.
* Quaternius passou a ser o caminho principal.

41. Todos os efeitos das classes e elementos

* Data: 22/11/2026.
* Decisão expressa de Robson: cobrir todos os elementos e classes no escopo inicial do combate.
* Diretriz: reutilização e orçamento rígido de desempenho.

42. Correção de abates antes do PvP

* Decisão técnica recomendada e incluída no planejamento.
* A proteção contra requisições repetidas deve ser validada no valtheria-testes antes de construir o PvP.

43. Autoridade do servidor

* Direção proposta para PvP: servidor valida dano, alvo, distância, zona, cooldown e ritmo de ações.
* Não considerar implementada no levantamento de 22/11.

3.9. Decisões sobre efeitos

44. Reutilização de scripts/fx.gd

* Decisão técnica recomendada: ampliar a biblioteca existente em vez de reconstruí-la.

45. Nove elementos

* Elementos identificados no código:
    1. Fogo.
    2. Gelo.
    3. Água.
    4. Luz.
    5. Sombra.
    6. Natureza.
    7. Terra.
    8. Vento.
    9. Raio.

46. Sem novas luzes dinâmicas de combate

* Diretriz de desempenho: não adicionar novas luzes dinâmicas para efeitos de combate.

47. Qualidade baixa

* Diretriz proposta: reduzir a quantidade de partículas pela metade.
* O sistema já possui FX.amount, multiplicador de quantidade.
* O valor 0,5 foi proposto por Claude para o modo baixo, ainda sujeito à validação.

48. Partículas CPU/GPU

* Robson estabeleceu inicialmente a diretriz de partículas por GPU.
* Claude recomendou manter CPUParticles3D, alegando que o renderizador de compatibilidade e a Intel UHD não garantem ganho com partículas de GPU.
* A divergência permanece aberta.
* A decisão final depende de benchmark comparativo.

3.10. Decisões e propostas de cronograma

49. Meta inicial de 04/12

* Proposta anterior do gerente.
* Baseada em um combate menor, inicialmente PvE.
* Foi descartada após Robson ampliar o escopo.

50. Meta de 18/12

* Proposta de revisão do gerente após a ampliação do escopo para PvE, PvP, todas as raças e todos os elementos.
* Meta de entrega candidata à avaliação, não data de lançamento.
* Margem de correção até 22/12.
* Não existe confirmação de que esse cronograma tenha sido executado ou mantido.

51. Não publicar após o primeiro teste

* Decisão permanente: a entrega de teste não autoriza publicação.
* Homologação depende de Robson.

3.11. Histórico de decisões e documentos identificados

Histórico de marcos técnicos:

Documento/marco	Assunto registrado
MESA-007	Unificação
MESA-009	Caminhos e desempenho
MESA-010	Sistemas
MESA-011	Proporções raciais
MESA-012	Aprovação de proporções
MESA-013	Geração procedural
MESA-014	Orc, Goblin, postura e arquitetura
MESA-015	Armas, bestiário e vilas
MESA-015.1	Rostos, chefes e Dragonite
MESA-016	Aplicação
MESA-017	Vila dos Anões
MESA-018	Vila Orc/Goblin
MESA-018.1	Umbraval
MESA-019	Vilas restantes
MESA-020	Arquitetura v1 das oito vilas
MESA-021	Revisão visual e lapidação planejadas

Histórico de decisões técnicas numeradas:

Identificação	Tema
D15	Grau SS
D24	Carmesim/Plasma
D25	Estrutura de armas
D26	Taxa de XP
D27	Habilidades raciais
D31	Estilo semi-realista
D32	POC V2
D33	Abstração de entrada
D34	Corpo CC0 e Meshy condicionado à autorização
D35	Adiar desativação de funções web
D36	Guia de identidade visual
D37	Publicação da Fase 1 não autorizada
D38	Teste isolado MPFB2
D39	Teste online isolado
D40	Projeto de testes separado
D41	Adaptação MPFB2 ao esqueleto
D42	Benchmark e diagnóstico
D43	Branch de testes
D45	Região de testes us-east-1
D46	Exclusão limitada a artefato antigo de teste
D50	Opção A: modelo/repintura de roupas CC0
D51	Protótipo em fases na branch de teste
D52	Javali original
D53	Javali-rei
D54	Texturas CC0
D55	Ordem de raças
D56	Benchmark no notebook de Robson
D57	Animações CC0 primeiro

A relação acima preserva os identificadores históricos. Nem todas as decisões possuem data exata, texto integral ou estado final disponível nesta transferência. Não presumir que toda decisão sugerida em um documento antigo permanece válida se houver decisão posterior que a substitua.

⸻

FIM DA PARTE 1 DE 5.

As seções seguintes devem continuar a partir da seção 4, sem repetir esta parte:

* PARTE 2: Narrativa.
* PARTE 3: Raças, classes, mundo, regiões, cidades e bestiário.
* PARTE 4: Sistemas, combate, equipamentos, economia, interface e cronograma.
* PARTE 5: Pendências, problemas conhecidos, arquivos, links, prompts e divergências.