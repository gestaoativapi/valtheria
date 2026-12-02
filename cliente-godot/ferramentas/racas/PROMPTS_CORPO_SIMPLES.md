# Corpos simples por raça (02/12/2026)

Mantidos como estão: **Anão** (m/f) e **Draconato/Dragonita**.
Refazer: humano, elfo branco, elfo negro (sombrio), orc, gigante, homem-fera (beastman). Masculino e feminino.

Regra: corpo simples e bem modelado, roupa inicial mínima (túnica/camisa lisa, calça, botas), sem detalhes,
sem cinto cheio de itens, sem capa, sem arma, sem escudo, sem elmo. Armaduras e armas entram depois, como
peças ajustadas por raça (molduras), não pintadas no corpo.

Fluxo (igual ao PADRAO_RACAS.md): Gemini (prancha + frente) → Hunyuan3D-2.1 grátis (Gen Shape) → `nova_raca.py`.
Uma conversa só no Gemini para manter o mesmo estilo.

## Prompt 1 (prancha) — trocar {DESCRIÇÃO}
Create an image. Original character design for a fantasy MMORPG (no existing IP). {DESCRIÇÃO}.
Simple, clean, well-modeled body with minimal starter clothing: plain fitted tunic, plain trousers, plain boots,
no belts with pouches, no jewelry, no armor, no weapons, no cape, no hood, no helmet.
Character turnaround sheet with exactly three full-body views side by side at the same scale: FRONT view,
LEFT SIDE view facing right, BACK view. Strict A-pose: arms straight and 40 degrees away from the body,
palms facing the thighs, fingers relaxed and separated; legs straight, feet shoulder-width apart flat on the ground.
Neutral expression, mouth closed. Semi-realistic stylized 3D game art, realistic proportions, clean topology look,
matte PBR materials, soft even studio lighting, no cast shadows. Perfectly flat, uniform pure chroma-key green background (RGB 0,177,64) filling the entire image, no floor, no gradient, no cast shadow, no text, no labels. Wide 16:9.

## Prompt 2 (frente)
Now only the FRONT view of this same character, identical outfit, strict A-pose, full body from head to feet
centered, portrait 3:4, same perfectly flat chroma-key green background (RGB 0,177,64), no floor, no shadow, no text.

## Descrições
- humano_m: human man, 1.78 m, athletic, short dark brown hair, light tan skin, brown eyes, off-white tunic, brown trousers, dark boots.
- humano_f: human woman, 1.66 m, athletic, shoulder-length chestnut hair tied back, light skin, green eyes, cream tunic, brown trousers, dark boots.
- elfo_m: white elf man, 1.85 m, slim, long straight silver-blond hair, pointed ears, pale skin, pale blue eyes, light grey tunic, grey trousers, soft boots.
- elfo_f: white elf woman, 1.72 m, slim, long silver-blond hair, pointed ears, pale skin, pale blue eyes, light grey tunic, grey trousers, soft boots.
- sombrio_m: dark elf man, 1.82 m, lean, white short hair, pointed ears, dark grey-violet skin, silver eyes, charcoal tunic, black trousers, dark boots.
- sombrio_f: dark elf woman, 1.70 m, lean, long white hair, pointed ears, dark grey-violet skin, silver eyes, charcoal tunic, black trousers, dark boots.
- orc_m: orc man, 2.05 m, very broad and muscular, green-grey skin, small lower tusks, short black hair, olive-brown sleeveless tunic, hide trousers, wrapped boots.
- orc_f: orc woman, 1.90 m, broad and muscular, green-grey skin, small lower tusks, black braided hair, olive-brown sleeveless tunic, hide trousers, wrapped boots.
- gigante_m: frost giant man, 2.6 m, massive, pale blue-grey skin, short white hair and beard, heavy build, plain grey-blue tunic, fur-free trousers, wrapped boots.
- gigante_f: frost giant woman, 2.4 m, tall and strong, pale blue-grey skin, long white hair, plain grey-blue tunic, trousers, wrapped boots.
- fera_m: beastman (wolf-like), 1.95 m, digitigrade legs, fur-covered body, wolf head, tail, clawed hands, simple sleeveless vest and short trousers, no boots (bare clawed feet).
- fera_f: beastwoman (wolf-like), 1.80 m, digitigrade legs, fur-covered body, wolf head, tail, clawed hands, simple sleeveless top and short trousers, no boots.

Obs.: a fera tem pernas digitígradas e cauda; o esqueleto oficial de 65 ossos não muda, então a fera pode
exigir ajuste de juntas (`--ajuste`) e é a última da fila.

## Lição (02/12): fundo verde chapado
Fundo cinza/branco confunde a recorte com túnica clara (vistas de lado/costas perdiam a roupa). Use fundo verde chapado e rode `nova_raca.py ... --conectado`.
Baixar do Gemini: botão de download da imagem; o Chrome grava .tmp na pasta Downloads (JPEG) — copiar com nome certo.
Hunyuan: abrir direto https://tencent-hunyuan3d-2-1.hf.space (o iframe do Hugging Face não aceita upload), Gen Shape, Export 40000 faces, Transform, Download.
