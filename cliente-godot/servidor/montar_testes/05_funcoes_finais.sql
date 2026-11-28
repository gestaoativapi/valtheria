-- Definições de todas as funções (game e public) do projeto de testes antigo, exportadas em 28/11/2026

-- game.acct
CREATE OR REPLACE FUNCTION game.acct()
 RETURNS game.accounts
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare a game.accounts;
begin
  select * into a from game.accounts where id = auth.uid();
  if not found then raise exception 'Conta não encontrada'; end if;
  if a.banned then raise exception 'Esta conta está banida'; end if;
  return a;
end $function$
;

-- game.add_prof
CREATE OR REPLACE FUNCTION game.add_prof(p_char uuid, k text, v integer)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  update game.characters set profs = jsonb_set(profs, array[k], to_jsonb(coalesce((profs->>k)::int, 0) + v)) where id = p_char
$function$
;

-- game.cadeia_v2
CREATE OR REPLACE FUNCTION game.cadeia_v2(p_class text)
 RETURNS text[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with recursive k(id, pai, d) as (
    select id, pai, 0 from game.classes_v2 where id = p_class
    union all select c.id, c.pai, k.d + 1 from game.classes_v2 c join k on c.id = k.pai where k.d < 6)
  select coalesce(array_agg(id order by d desc), '{}') from k;
$function$
;

-- game.ch
CREATE OR REPLACE FUNCTION game.ch(p_char uuid)
 RETURNS game.characters
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; a game.accounts;
begin
  a := game.acct();
  select * into c from game.characters where id = p_char and owner = a.id;
  if not found then raise exception 'Personagem inválido'; end if;
  return c;
end $function$
;

-- game.clan_req
CREATE OR REPLACE FUNCTION game.clan_req(l integer)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case l when 2 then '{"points":200,"members":2,"aurum":10000}'::jsonb when 3 then '{"points":800,"members":3,"aurum":30000}' when 4 then '{"points":2000,"members":5,"aurum":80000,"items":{"gema":5}}'
    when 5 then '{"points":5000,"members":6,"aurum":150000,"items":{"gema":10}}' when 6 then '{"points":10000,"members":8,"aurum":300000,"items":{"gema":15,"fragmento":3}}' when 7 then '{"points":20000,"members":10,"aurum":500000,"items":{"fragmento":6}}'
    when 8 then '{"points":35000,"members":12,"aurum":800000,"items":{"fragmento":10}}' when 9 then '{"points":55000,"members":15,"aurum":1200000,"items":{"gema":30,"fragmento":15}}' when 10 then '{"points":80000,"members":18,"aurum":2000000,"items":{"fragmento":25}}' else null end $function$
;

-- game.classe_v2
CREATE OR REPLACE FUNCTION game.classe_v2(c game.characters)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((select id from game.classes_v2 where id = c.class_id),
                  (select id from game.classes_v2 where rank = 0 and raca = c.race order by id limit 1));
$function$
;

-- game.gm_ok
CREATE OR REPLACE FUNCTION game.gm_ok(c game.characters)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$ select coalesce((select is_gm from game.accounts where id = c.owner), false) $function$
;

-- game.in_safe
CREATE OR REPLACE FUNCTION game.in_safe(px real, pz real)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  select exists (select 1 from game.towns where (x - px) ^ 2 + (z - pz) ^ 2 < 70 * 70) or ((1900 - px) ^ 2 + (1712 - pz) ^ 2 < 20 * 20)
$function$
;

-- game.inv_add
CREATE OR REPLACE FUNCTION game.inv_add(p_char uuid, p_item text, p_qty integer)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  insert into game.inventory values (p_char, p_item, p_qty) on conflict (char_id, item_id) do update set qty = game.inventory.qty + excluded.qty
$function$
;

-- game.inv_take
CREATE OR REPLACE FUNCTION game.inv_take(p_char uuid, p_item text, p_qty integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare have int;
begin
  select qty into have from game.inventory where char_id = p_char and item_id = p_item for update;
  if coalesce(have, 0) < p_qty then raise exception 'Faltam itens: % (tem %, precisa %)', (select name from game.items where id = p_item), coalesce(have, 0), p_qty; end if;
  if have = p_qty then delete from game.inventory where char_id = p_char and item_id = p_item;
  else update game.inventory set qty = qty - p_qty where char_id = p_char and item_id = p_item; end if;
end $function$
;

-- game.max_hpmp
CREATE OR REPLACE FUNCTION game.max_hpmp(c game.characters)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare r game.races; cl game.classes; f real; s_hp real := 0; s_mp real := 0; v text; it game.items;
begin
  select * into r from game.races where race = c.race and type = c.type;
  select * into cl from game.classes where id = c.class_id;
  for v in select value from jsonb_each_text(coalesce(c.equipment, '{}'::jsonb)) loop
    select * into it from game.items where id = v;
    if found then s_hp := s_hp + coalesce((it.data->'stats'->>'hp')::real, 0); s_mp := s_mp + coalesce((it.data->'stats'->>'mp')::real, 0); end if;
  end loop;
  f := power(1.05, c.level - 1);
  return jsonb_build_object('hp', r.hp * f * (1 + 0.03 * coalesce(cl.rank, 0)) + s_hp, 'mp', r.mp * f * (1 + 0.02 * coalesce(cl.rank, 0)) + s_mp);
end $function$
;

-- game.meu_grupo
CREATE OR REPLACE FUNCTION game.meu_grupo(p_char uuid)
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select party_id from game.party_members where char_id = p_char;
$function$
;

-- game.my_char_ids
CREATE OR REPLACE FUNCTION game.my_char_ids()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  select id from game.characters where owner = auth.uid()
$function$
;

-- game.nearest_town
CREATE OR REPLACE FUNCTION game.nearest_town(px real, pz real)
 RETURNS game.towns
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  select * from game.towns order by (x - px) ^ 2 + (z - pz) ^ 2 limit 1
$function$
;

-- game.need
CREATE OR REPLACE FUNCTION game.need(l integer)
 RETURNS bigint
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'game', 'public'
AS $function$ select round(50 * power(l, 2.4))::bigint $function$
;

-- game.on_new_user
CREATE OR REPLACE FUNCTION game.on_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
begin
  insert into game.accounts (id, username) values (new.id, coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1)));
  return new;
end $function$
;

-- game.ph_monstro
CREATE OR REPLACE FUNCTION game.ph_monstro(lv integer, boss boolean)
 RETURNS bigint
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select (ceil(3 * power(greatest(lv, 1), 1.35)) * case when boss then 8 else 1 end)::bigint;
$function$
;

-- game.plvl
CREATE OR REPLACE FUNCTION game.plvl(p jsonb, k text)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'game', 'public'
AS $function$ select floor(sqrt(coalesce((p->>k)::numeric, 0) / 40))::int $function$
;

-- game.power
CREATE OR REPLACE FUNCTION game.power(c game.characters)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare r game.races; cl game.classes; w game.items; f real; rm real; magic boolean; patk real; matk real; pdef real; mdef real; hp real;
  s_patk real := 0; s_matk real := 0; s_pdef real := 0; s_mdef real := 0; s_hp real := 0; s_mpct real := 0; k text; v text; it game.items; em real; wm real;
begin
  select * into r from game.races where race = c.race and type = c.type;
  select * into cl from game.classes where id = c.class_id;
  select * into w from game.items where id = c.equipment->>'arma';
  for k, v in select key, value from jsonb_each_text(coalesce(c.equipment, '{}'::jsonb)) loop
    if k = 'arma' then continue; end if;
    select * into it from game.items where id = v; if not found then continue; end if;
    s_patk := s_patk + coalesce((it.data->'stats'->>'patk')::real, 0);
    s_matk := s_matk + coalesce((it.data->'stats'->>'matk')::real, 0);
    em := 1 + 0.04 * coalesce((c.enchant->>v)::int, 0);
    s_pdef := s_pdef + coalesce((it.data->'stats'->>'pdef')::real, 0) * em;
    s_mdef := s_mdef + coalesce((it.data->'stats'->>'mdef')::real, 0) * em;
    s_hp := s_hp + coalesce((it.data->'stats'->>'hp')::real, 0);
    s_mpct := s_mpct + coalesce((it.data->'stats'->>'matkPct')::real, 0);
  end loop;
  wm := 1 + 0.05 * coalesce((c.enchant->>(c.equipment->>'arma'))::int, 0);
  f := power(1.05, c.level - 1); rm := (array[1, 1.1, 1.25, 1.45])[cl.rank + 1];
  magic := coalesce(w.kind = 'cajado', c.type = 'm');
  patk := (r.patk + coalesce((w.data->'stats'->>'patk')::real, 0) * wm + s_patk) * f * rm;
  matk := (r.matk + coalesce((w.data->'stats'->>'matk')::real, 0) * wm + s_matk) * f * rm * (1 + s_mpct);
  pdef := (r.pdef + s_pdef) * f;
  mdef := (r.mdef + s_mdef) * f;
  hp := r.hp * f * (1 + 0.03 * cl.rank) + s_hp;
  return jsonb_build_object('magic', magic, 'atk', case when magic then matk else patk end, 'pdef', pdef, 'mdef', mdef, 'hp', hp);
end $function$
;

-- game.ritmo_ok
CREATE OR REPLACE FUNCTION game.ritmo_ok(p_char uuid, p_fam text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r game.ritmo_abate; motivo text;
begin
  insert into game.ritmo_abate (char_id) values (p_char) on conflict do nothing;
  select * into r from game.ritmo_abate where char_id = p_char for update;  -- trava por personagem: pedidos simultâneos entram em fila
  if now() - r.janela_ini > interval '60 seconds' then
    r.janela_ini := now(); r.n_janela := 0;
  end if;
  if now() - r.ultimo < interval '800 milliseconds' then
    motivo := 'Abates rápidos demais';
  elsif r.n_janela >= 70 then
    motivo := 'Limite de abates por minuto';
  end if;
  if motivo is not null then
    update game.ritmo_abate set recusados = recusados + 1, janela_ini = r.janela_ini, n_janela = r.n_janela where char_id = p_char;
    insert into game.alertas (char_id, kind, data) values (p_char, 'ritmo_abate',
      jsonb_build_object('fam', p_fam, 'motivo', motivo, 'ms_desde_ultimo', round(extract(epoch from (now() - r.ultimo)) * 1000), 'n_janela', r.n_janela));
    return motivo;
  end if;
  update game.ritmo_abate set ultimo = now(), janela_ini = r.janela_ini, n_janela = r.n_janela + 1 where char_id = p_char;
  return null;
end $function$
;

-- game.siege_next
CREATE OR REPLACE FUNCTION game.siege_next()
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
AS $function$
  with t as (select (now() at time zone 'America/Fortaleza')::date as d), c as (select g::date as s from t, generate_series(t.d, t.d + 45, interval '1 day') g where extract(dow from g) = 6 and extract(day from g) <= 7)
  select ((min(s) + time '16:00') at time zone 'America/Fortaleza') from c where (s + time '16:00') at time zone 'America/Fortaleza' > now() $function$
;

-- game.siege_open
CREATE OR REPLACE FUNCTION game.siege_open()
 RETURNS boolean
 LANGUAGE sql
 STABLE
AS $function$
  with t as (select now() at time zone 'America/Fortaleza' as n) select (extract(hour from n) between 16 and 21) and ((extract(dow from n) = 6 and extract(day from n) <= 7) or (extract(dow from n) = 0 and extract(day from n) between 2 and 8)) from t $function$
;

-- game.xp_add
CREATE OR REPLACE FUNCTION game.xp_add(p_id uuid, p_xp bigint)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; ups int := 0;
begin
  select * into c from game.characters where id = p_id for update;
  c.xp := greatest(0, c.xp + p_xp);
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  if c.level >= 80 then c.xp := least(c.xp, game.need(80)); end if;
  update game.characters set xp = c.xp, level = c.level where id = p_id;
  return ups;
end $function$
;

-- game.zone_at
CREATE OR REPLACE FUNCTION game.zone_at(px real, pz real)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare t game.cidades; best game.cidades; bd real := 1e9; d real; w real; wb real; real_d real; k real;
begin
  for t in select * from game.cidades loop
    w := case when t.size = 'capital' then 200 when t.size = 'grande' then 128 when t.special = 'submarina' then 84 when t.special = 'ilha' then 60 else 86 end;
    d := case when t.size in ('capital','grande') then greatest(abs(px - t.x), abs(pz - t.z)) else sqrt((px - t.x)^2 + (pz - t.z)^2) end;
    if d - w < bd then bd := d - w; best := t; wb := w; end if;
  end loop;
  if best.id is null then return null; end if;
  real_d := case when best.size in ('capital','grande') then greatest(abs(px - best.x), abs(pz - best.z)) else sqrt((px - best.x)^2 + (pz - best.z)^2) end;
  k := least(1, greatest(0, (real_d - (wb - 12)) / 450.0));
  return jsonb_build_object('id', best.id, 'band', best.band, 'safe', real_d < wb - 12, 'dist', real_d,
    'L', greatest(1, round(best.lvl_min + (best.lvl_max - best.lvl_min) * k)::int));
end $function$
;

-- public.game_chars
CREATE OR REPLACE FUNCTION public.game_chars()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare a game.accounts;
begin
  a := game.acct();
  return jsonb_build_object('is_gm', a.is_gm, 'username', a.username, 'chars', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'race', race, 'type', type, 'gender', gender,
    'hair', hair, 'hair_color', hair_color, 'skin', skin, 'look', look, 'class_id', class_id, 'level', level, 'equipment', equipment) order by created_at) from game.characters where owner = a.id), '[]'::jsonb));
end $function$
;

-- public.game_chat
CREATE OR REPLACE FUNCTION public.game_chat(p_char uuid, p_msg text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m text := left(trim(p_msg), 200);
begin
  c := game.ch(p_char); if m = '' then return; end if;
  if c.last_chat > now() - interval '0.8 seconds' then raise exception 'Calma, uma mensagem por vez'; end if;
  update game.characters set last_chat = now() where id = c.id;
  insert into game.chat (char_id, name, is_gm, kind, msg) values (c.id, c.name, game.gm_ok(c), 'chat', m);
end $function$
;

-- public.game_chat_recent
CREATE OR REPLACE FUNCTION public.game_chat_recent()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  select coalesce(jsonb_agg(row_to_json(t) order by t.id), '[]'::jsonb) from (select id, name, is_gm, kind, msg from game.chat where kind in ('chat','anuncio','sistema') order by id desc limit 30) t
$function$
;

-- public.game_clan_answer
CREATE OR REPLACE FUNCTION public.game_clan_answer(p_char uuid, p_clan uuid, p_accept boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; k game.clans;
begin
  c := game.ch(p_char);
  if not exists (select 1 from game.clan_invites where clan_id = p_clan and char_id = c.id) then raise exception 'Convite não encontrado'; end if;
  if p_accept then
    if exists (select 1 from game.clan_members where char_id = c.id) then raise exception 'Você já está em um clã'; end if;
    select * into k from game.clans where id = p_clan;
    if (select count(*) from game.clan_members where clan_id = k.id) >= 8 + 4 * k.level then raise exception 'Clã cheio'; end if;
    insert into game.clan_members(char_id, clan_id) values (c.id, p_clan); delete from game.clan_invites where char_id = c.id;
  else delete from game.clan_invites where clan_id = p_clan and char_id = c.id; end if;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_capture
CREATE OR REPLACE FUNCTION public.game_clan_capture(p_char uuid, p_castle text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; k game.clans; ca game.castles;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice') then raise exception 'Só o líder ou o vice podem tomar o trono'; end if;
  select * into k from game.clans where id = m.clan_id; if k.level < 4 then raise exception 'O clã precisa ser nível 4 para guerrear por castelos'; end if;
  select * into ca from game.castles where id = p_castle for update; if not found then raise exception 'Castelo inválido'; end if;
  if not game.siege_open() and not game.gm_ok(c) then raise exception 'A guerra de castelos só acontece no primeiro fim de semana do mês, das 16h às 22h'; end if;
  if (c.x - ca.x) ^ 2 + (c.z - ca.z) ^ 2 > 30 * 30 then raise exception 'Você precisa estar na sala do trono'; end if;
  if ca.owner = k.id then raise exception 'Seu clã já domina este castelo'; end if;
  if exists (select 1 from game.castles where owner = k.id) then update game.castles set owner = null, since = null where owner = k.id; end if;
  update game.castles set owner = k.id, since = now() where id = ca.id;
  insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'anuncio', 'O clã ' || k.name || ' [' || k.tag || '] conquistou o ' || ca.name || '!');
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_create
CREATE OR REPLACE FUNCTION public.game_clan_create(p_char uuid, p_name text, p_tag text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; nm text := btrim(p_name); tg text := upper(btrim(p_tag)); kid uuid;
begin
  c := game.ch(p_char);
  if exists (select 1 from game.clan_members where char_id = c.id) then raise exception 'Você já está em um clã'; end if;
  if c.level < 10 then raise exception 'É preciso nível 10 para fundar um clã'; end if;
  if nm !~ '^[A-Za-zÀ-ÿ0-9 ]{3,20}$' then raise exception 'Nome do clã: 3 a 20 letras ou números'; end if;
  if tg !~ '^[A-Z0-9]{2,4}$' then raise exception 'Sigla: 2 a 4 letras ou números'; end if;
  if exists (select 1 from game.clans where lower(name) = lower(nm) or tag = tg) then raise exception 'Já existe um clã com esse nome ou sigla'; end if;
  if c.aurum < 5000 then raise exception 'Fundar um clã custa 5.000 de aurum'; end if;
  update game.characters set aurum = aurum - 5000 where id = c.id;
  insert into game.clans(name, tag, leader) values (nm, tg, c.id) returning id into kid;
  insert into game.clan_members(char_id, clan_id, rank) values (c.id, kid, 'lider');
  delete from game.clan_invites where char_id = c.id;
  insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' fundou o clã ' || nm || ' [' || tg || ']!');
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_donate
CREATE OR REPLACE FUNCTION public.game_clan_donate(p_char uuid, p_aurum bigint, p_item text DEFAULT NULL::text, p_qty integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found then raise exception 'Você não está em um clã'; end if;
  if coalesce(p_aurum, 0) > 0 then if c.aurum < p_aurum then raise exception 'Aurum insuficiente'; end if;
    update game.characters set aurum = aurum - p_aurum where id = c.id; update game.clans set bank = bank + p_aurum where id = m.clan_id; update game.clan_members set contrib = contrib + p_aurum / 100 where char_id = c.id; end if;
  if p_item is not null and p_qty > 0 then if p_item not in ('gema','fragmento') then raise exception 'O clã aceita apenas gemas e fragmentos'; end if;
    perform game.inv_take(c.id, p_item, p_qty);
    update game.clans set items = jsonb_set(items, array[p_item], to_jsonb(coalesce((items->>p_item)::int, 0) + p_qty)) where id = m.clan_id; update game.clan_members set contrib = contrib + p_qty * 50 where char_id = c.id; end if;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_info
CREATE OR REPLACE FUNCTION public.game_clan_info(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; k game.clans; r jsonb := '{}';
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id;
  if found then select * into k from game.clans where id = m.clan_id;
    r := jsonb_build_object('clan', jsonb_build_object('id', k.id, 'name', k.name, 'tag', k.tag, 'leader', k.leader, 'level', k.level, 'points', k.points, 'bank', k.bank, 'items', k.items, 'flag', k.flag, 'notice', k.notice, 'my_rank', m.rank, 'my_contrib', m.contrib, 'req', game.clan_req(k.level + 1),
      'members', (select coalesce(jsonb_agg(jsonb_build_object('id', ch.id, 'name', ch.name, 'level', ch.level, 'class_id', ch.class_id, 'race', ch.race, 'rank', mm.rank, 'contrib', mm.contrib) order by case mm.rank when 'lider' then 0 when 'vice' then 1 when 'general' then 2 when 'tesoureiro' then 3 when 'capitao' then 4 when 'membro' then 5 else 6 end, ch.level desc), '[]') from game.clan_members mm join game.characters ch on ch.id = mm.char_id where mm.clan_id = k.id),
      'pending', (select coalesce(jsonb_agg(ch.name), '[]') from game.clan_invites i join game.characters ch on ch.id = i.char_id where i.clan_id = k.id)));
  end if;
  return r || jsonb_build_object('invites', (select coalesce(jsonb_agg(jsonb_build_object('clan_id', k2.id, 'name', k2.name, 'tag', k2.tag, 'level', k2.level, 'by', i.by_name)), '[]') from game.clan_invites i join game.clans k2 on k2.id = i.clan_id where i.char_id = c.id),
    'castles', (select coalesce(jsonb_agg(jsonb_build_object('id', ca.id, 'name', ca.name, 'owner', ca.owner, 'owner_name', k3.name, 'owner_tag', k3.tag, 'owner_flag', k3.flag, 'owner_level', k3.level, 'since', ca.since)), '[]') from game.castles ca left join game.clans k3 on k3.id = ca.owner),
    'top', (select coalesce(jsonb_agg(x), '[]') from (select jsonb_build_object('name', name, 'tag', tag, 'level', level, 'points', points, 'flag', flag, 'n', (select count(*) from game.clan_members where clan_id = cl.id)) x from game.clans cl order by level desc, points desc limit 10) q),
    'siege', jsonb_build_object('open', game.siege_open(), 'next', game.siege_next()));
end $function$
;

-- public.game_clan_invite
CREATE OR REPLACE FUNCTION public.game_clan_invite(p_char uuid, p_name text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; k game.clans; t game.characters;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice','general') then raise exception 'Só líder, vice ou general podem convidar'; end if;
  select * into k from game.clans where id = m.clan_id;
  select * into t from game.characters where lower(name) = lower(btrim(p_name)); if not found then raise exception 'Personagem não encontrado'; end if;
  if exists (select 1 from game.clan_members where char_id = t.id) then raise exception '% já está em um clã', t.name; end if;
  if (select count(*) from game.clan_members where clan_id = k.id) >= 8 + 4 * k.level then raise exception 'Clã cheio (limite % membros no nível %)', 8 + 4 * k.level, k.level; end if;
  insert into game.clan_invites(clan_id, char_id, by_name) values (k.id, t.id, c.name) on conflict do nothing;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_leave
CREATE OR REPLACE FUNCTION public.game_clan_leave(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; n int;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found then raise exception 'Você não está em um clã'; end if;
  select count(*) into n from game.clan_members where clan_id = m.clan_id;
  if m.rank = 'lider' then if n > 1 then raise exception 'Passe a liderança antes de sair (ou remova os membros para dissolver)'; end if; delete from game.clans where id = m.clan_id;
  else delete from game.clan_members where char_id = c.id; end if;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_levelup
CREATE OR REPLACE FUNCTION public.game_clan_levelup(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; k game.clans; rq jsonb; it record; n int;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice') then raise exception 'Só o líder ou o vice evoluem o clã'; end if;
  select * into k from game.clans where id = m.clan_id for update; rq := game.clan_req(k.level + 1); if rq is null then raise exception 'O clã já está no nível máximo'; end if;
  select count(*) into n from game.clan_members where clan_id = k.id;
  if k.points < (rq->>'points')::bigint then raise exception 'Faltam pontos de caça do clã (% de %)', k.points, rq->>'points'; end if;
  if n < (rq->>'members')::int then raise exception 'O clã precisa de % membros', rq->>'members'; end if;
  if k.bank < (rq->>'aurum')::bigint then raise exception 'Tesouro insuficiente (% de %)', k.bank, rq->>'aurum'; end if;
  for it in select key, value::int v from jsonb_each_text(coalesce(rq->'items', '{}')) loop if coalesce((k.items->>it.key)::int, 0) < it.v then raise exception 'Faltam itens doados: % x%', it.key, it.v; end if; end loop;
  for it in select key, value::int v from jsonb_each_text(coalesce(rq->'items', '{}')) loop k.items := jsonb_set(k.items, array[it.key], to_jsonb((k.items->>it.key)::int - it.v)); end loop;
  update game.clans set level = level + 1, bank = bank - (rq->>'aurum')::bigint, items = k.items where id = k.id;
  insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', 'O clã ' || k.name || ' [' || k.tag || '] alcançou o nível ' || (k.level + 1) || '!');
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_manage
CREATE OR REPLACE FUNCTION public.game_clan_manage(p_char uuid, p_target uuid, p_action text, p_rank text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; t game.clan_members; lim int;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found then raise exception 'Você não está em um clã'; end if;
  select * into t from game.clan_members where char_id = p_target and clan_id = m.clan_id; if not found then raise exception 'Membro não encontrado'; end if;
  if t.rank = 'lider' then raise exception 'O líder não pode ser alterado assim'; end if;
  if p_action = 'kick' then if m.rank not in ('lider','vice') or (m.rank = 'vice' and t.rank = 'vice') then raise exception 'Sem permissão para remover'; end if; delete from game.clan_members where char_id = p_target;
  elsif p_action = 'rank' then if m.rank <> 'lider' then raise exception 'Só o líder nomeia cargos'; end if;
    if p_rank not in ('vice','general','tesoureiro','capitao','membro','recruta') then raise exception 'Cargo inválido'; end if;
    lim := case p_rank when 'vice' then 1 when 'general' then 2 when 'tesoureiro' then 1 when 'capitao' then 4 else 999 end;
    if (select count(*) from game.clan_members where clan_id = m.clan_id and rank = p_rank and char_id <> p_target) >= lim then raise exception 'Limite de % para o cargo %', lim, p_rank; end if;
    update game.clan_members set rank = p_rank where char_id = p_target;
  elsif p_action = 'leader' then if m.rank <> 'lider' then raise exception 'Só o líder passa a liderança'; end if;
    update game.clan_members set rank = 'vice' where char_id = c.id; update game.clan_members set rank = 'lider' where char_id = p_target; update game.clans set leader = p_target where id = m.clan_id;
    update game.clan_members set rank = 'membro' where clan_id = m.clan_id and rank = 'vice' and char_id <> c.id;
  else raise exception 'Ação inválida'; end if;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_clan_set
CREATE OR REPLACE FUNCTION public.game_clan_set(p_char uuid, p_flag jsonb DEFAULT NULL::jsonb, p_notice text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; m game.clan_members; k game.clans;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice') then raise exception 'Só o líder ou o vice alteram isso'; end if;
  select * into k from game.clans where id = m.clan_id;
  if p_flag is not null then if k.level < 3 then raise exception 'A bandeira é liberada no nível 3 do clã'; end if; if m.rank <> 'lider' then raise exception 'Só o líder define a bandeira'; end if;
    update game.clans set flag = jsonb_build_object('e', left(p_flag->>'e', 8), 'c', left(p_flag->>'c', 9)) where id = k.id; end if;
  if p_notice is not null then update game.clans set notice = left(p_notice, 200) where id = k.id; end if;
  return public.game_clan_info(p_char);
end $function$
;

-- public.game_class_change
CREATE OR REPLACE FUNCTION public.game_class_change(p_char uuid, p_class text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; nc game.classes;
begin
  c := game.ch(p_char);
  select * into nc from game.classes where id = p_class; if not found then raise exception 'Classe inexistente'; end if;
  if nc.parent is distinct from c.class_id then raise exception 'Essa classe não é compatível com a sua classe atual'; end if;
  if c.level < (array[1, 20, 40, 76])[nc.rank + 1] then raise exception 'Requer nível %', (array[1, 20, 40, 76])[nc.rank + 1]; end if;
  if not game.in_safe(c.x, c.z) then raise exception 'Fale com o Mestre de Classes em uma cidade'; end if;
  update game.characters set class_id = nc.id where id = c.id;
  insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' tornou-se ' || nc.name || '!');
  return nc.name;
end $function$
;

-- public.game_class_change2
CREATE OR REPLACE FUNCTION public.game_class_change2(p_char uuid, p_class text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; nc game.classes_v2; atual text;
begin
  c := game.ch(p_char);
  select * into nc from game.classes_v2 where id = p_class;
  if not found then raise exception 'Classe inexistente'; end if;
  atual := game.classe_v2(c);
  if nc.pai is distinct from atual then raise exception 'Essa classe não continua a sua classe atual'; end if;
  if nc.raca <> c.race then raise exception 'Essa classe é de outra raça'; end if;
  if c.level < nc.nivel then raise exception 'Requer nível %', nc.nivel; end if;
  -- cidade: zona segura do mapa novo (capital e vilas) ou cidade antiga
  if not (coalesce((game.zone_at(c.x, c.z) ->> 'safe')::boolean, false) or game.in_safe(c.x, c.z)) then
    raise exception 'Fale com o Mestre de Classes em uma cidade';
  end if;
  update game.characters set class_id = nc.id where id = c.id;
  insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' tornou-se ' || nc.nome || '!');
  return jsonb_build_object('classe', nc.id, 'nome', nc.nome);
end $function$
;

-- public.game_craft
CREATE OR REPLACE FUNCTION public.game_craft(p_char uuid, p_recipe text, p_times integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; r game.recipes; k text; v int; cls game.classes; outq int; bonus int := 0;
begin
  c := game.ch(p_char);
  select * into r from game.recipes where id = p_recipe; if not found then raise exception 'Receita inexistente'; end if;
  if p_times < 1 or p_times > 50 then raise exception 'Quantidade inválida'; end if;
  if game.plvl(c.profs, r.prof) < r.grade * 4 then raise exception 'Requer % nível %', initcap(r.prof), r.grade * 4; end if;
  for k, v in select key, value::int from jsonb_each_text(r.inputs) loop perform game.inv_take(c.id, k, v * p_times); end loop;
  select * into cls from game.classes where id = c.class_id;
  outq := r.out_qty * p_times;
  if cls.bonus = 'forja' and r.station = 'forja' then for i in 1..p_times loop if random() < 0.12 + 0.06 * cls.rank then bonus := bonus + 1; end if; end loop; end if;
  perform game.inv_add(c.id, r.out_item, outq + bonus);
  perform game.add_prof(c.id, r.prof, r.xp * p_times * case when cls.bonus = 'forja' then 2 else 1 end);
  return jsonb_build_object('item', r.out_item, 'qty', outq + bonus, 'bonus', bonus, 'xp', r.xp * p_times);
end $function$
;

-- public.game_create_char
CREATE OR REPLACE FUNCTION public.game_create_char(p_name text, p_race text, p_type text, p_gender text, p_hair integer, p_hair_color integer, p_skin integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare a game.accounts; cl game.classes; nm text := trim(p_name); nid uuid; w text; ar text;
begin
  a := game.acct();
  if (select count(*) from game.characters where owner = a.id) >= 3 then raise exception 'Limite de 3 personagens por conta'; end if;
  if nm !~ '^[[:alpha:]0-9_]{3,16}$' then raise exception 'Nome: 3 a 16 letras ou números, sem espaços'; end if;
  if nm ~* '(gm|admin|moderador)' then raise exception 'Nome reservado'; end if;
  if exists (select 1 from game.characters where lower(name) = lower(nm)) then raise exception 'Esse nome já existe'; end if;
  select * into cl from game.classes where race = p_race and type = p_type and rank = 0;
  if not found then raise exception 'Combinação de raça e tipo inválida'; end if;
  w := case cl.arch when 'mago' then 'cajado_ng' when 'xama' then 'cajado_ng' when 'artesao' then 'martelo_ng' else 'espadao_ng' end;
  ar := case when p_type = 'm' then 'robe_ng' else 'pesada_ng' end;
  insert into game.characters (owner, name, race, type, gender, hair, hair_color, skin, class_id, equipment, x, z)
  values (a.id, nm, p_race, p_type, case when p_gender = 'f' then 'f' else 'm' end, greatest(0, least(3, p_hair)), greatest(0, least(7, p_hair_color)), greatest(0, least(3, p_skin)),
          cl.id, jsonb_build_object('arma', w, 'armadura', ar), 1500 + (random() * 10 - 5), 2578 + (random() * 6 - 3))
  returning id into nid;
  perform game.inv_add(nid, 'pocao_hp', 8); perform game.inv_add(nid, 'retorno', 2);
  return nid;
end $function$
;

-- public.game_create_char2
CREATE OR REPLACE FUNCTION public.game_create_char2(p_name text, p_race text, p_type text, p_gender text, p_look jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare a game.accounts; cl game.classes; nm text := trim(p_name); nid uuid; w text; ar text; lk jsonb;
  ci int := 0;
begin
  a := game.acct();
  if (select count(*) from game.characters where owner = a.id) >= 3 then raise exception 'Limite de 3 personagens por conta'; end if;
  if nm !~ '^[[:alpha:]0-9_]{3,16}$' then raise exception 'Nome: 3 a 16 letras ou números, sem espaços'; end if;
  if nm ~* '(gm|admin|moderador)' then raise exception 'Nome reservado'; end if;
  if exists (select 1 from game.characters where lower(name) = lower(nm)) then raise exception 'Esse nome já existe'; end if;
  select * into cl from game.classes where race = p_race and type = p_type and rank = 0;
  if not found then raise exception 'Combinação de raça e caminho inválida'; end if;
  w := case cl.arch when 'tanque' then 'espada' when 'guerreiro' then 'espadao' when 'arqueiro' then 'arco' when 'adaga' then 'adaga'
       when 'monge' then 'punhos' when 'artesao' then 'martelo' else 'cajado' end || '_ng';
  ar := case cl.arch when 'tanque' then 'pesada' when 'guerreiro' then 'pesada' when 'artesao' then 'pesada'
       when 'arqueiro' then 'leve' when 'adaga' then 'leve' when 'monge' then 'leve' else 'robe' end || '_ng';
  lk := jsonb_build_object(
    'face', greatest(0, least(3, coalesce((p_look->>'face')::int, 0))),
    'eyes', greatest(0, least(3, coalesce((p_look->>'eyes')::int, 0))),
    'eye_color', greatest(0, least(5, coalesce((p_look->>'eye_color')::int, 0))),
    'scar', greatest(0, least(3, coalesce((p_look->>'scar')::int, 0))),
    'beard', greatest(0, least(2, coalesce((p_look->>'beard')::int, 0))),
    'hair', greatest(0, least(5, coalesce((p_look->>'hair')::int, 0))),
    'hair_color', greatest(0, least(9, coalesce((p_look->>'hair_color')::int, 0))),
    'skin', greatest(0, least(4, coalesce((p_look->>'skin')::int, 0))));
  insert into game.characters (owner, name, race, type, gender, hair, hair_color, skin, face, look, class_id, equipment, x, z)
  values (a.id, nm, p_race, p_type, case when p_gender = 'f' then 'f' else 'm' end, (lk->>'hair')::int, (lk->>'hair_color')::int, (lk->>'skin')::int, (lk->>'face')::int, lk,
          cl.id, jsonb_build_object('arma', w, 'armadura', ar) || case when cl.arch = 'tanque' then '{"escudo":"escudo_ng"}'::jsonb else '{}'::jsonb end, 1500 + (random() * 10 - 5), 2578 + (random() * 6 - 3))
  returning id into nid;
  perform game.inv_add(nid, 'pocao_hp', 8); perform game.inv_add(nid, 'retorno', 2);
  return nid;
end $function$
;

-- public.game_delete_char
CREATE OR REPLACE FUNCTION public.game_delete_char(p_char uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters;
begin c := game.ch(p_char); delete from game.characters where id = c.id; end $function$
;

-- public.game_die
CREATE OR REPLACE FUNCTION public.game_die(p_char uuid, p_pvp boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; t game.towns; lost bigint := 0; dropped text := null; r_inv game.inventory;
begin
  c := game.ch(p_char);
  if c.karma > 0 then
    lost := round(game.need(c.level) * 0.10);
    if random() < 0.35 then
      select * into r_inv from game.inventory where char_id = c.id order by random() limit 1;
      if found then dropped := r_inv.item_id; perform game.inv_take(c.id, r_inv.item_id, greatest(1, r_inv.qty / 2)); end if;
    end if;
  elsif not p_pvp then lost := round(game.need(c.level) * 0.04);
  end if;
  lost := least(lost, c.xp);
  t := game.nearest_town(c.x, c.z);
  update game.characters set xp = greatest(0, xp - lost), x = t.x + random() * 8 - 4, z = t.z + 25 + random() * 4 where id = c.id returning x, z into c.x, c.z;
  return jsonb_build_object('x', c.x, 'z', c.z, 'town', t.name, 'xp_lost', lost, 'dropped', dropped);
end $function$
;

-- public.game_enchant
CREATE OR REPLACE FUNCTION public.game_enchant(p_char uuid, p_slot text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; it game.items; sc text; n int; ok boolean; ch real;
begin
  c := game.ch(p_char);
  select * into it from game.items where id = c.equipment->>p_slot; if not found then raise exception 'Nada equipado nesse espaço'; end if;
  sc := (case when p_slot = 'arma' then 'enc_arma_' else 'enc_arm_' end) || lower((array['NG','D','C','B','A','S'])[it.grade + 1]);
  n := coalesce((c.enchant->>it.id)::int, 0);
  if n >= 16 then raise exception 'Já está no máximo (+16)'; end if;
  perform game.inv_take(c.id, sc, 1);
  ch := case when n < 3 then 1 else greatest(0.08, 0.72 - (n - 3) * 0.05) end;
  ok := random() < ch;
  update game.characters set enchant = enchant || jsonb_build_object(it.id, case when ok then n + 1 else 0 end) where id = c.id;
  if ok and n + 1 >= 7 then insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' encantou ' || it.name || ' para +' || (n + 1) || '!'); end if;
  return jsonb_build_object('ok', ok, 'level', case when ok then n + 1 else 0 end, 'item', it.id);
end $function$
;

-- public.game_equip
CREATE OR REPLACE FUNCTION public.game_equip(p_char uuid, p_item text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; it game.items; old text; req int;
begin
  c := game.ch(p_char);
  select * into it from game.items where id = p_item; if not found or it.slot is null then raise exception 'Item não equipável'; end if;
  req := (array[1, 20, 40, 52, 61, 76])[it.grade + 1];
  if c.level < req then raise exception 'Equipamento de grau % exige nível %', (array['NG','D','C','B','A','S'])[it.grade + 1], req; end if;
  perform game.inv_take(c.id, p_item, 1);
  old := c.equipment->>it.slot; if old is not null then perform game.inv_add(c.id, old, 1); end if;
  update game.characters set equipment = equipment || jsonb_build_object(it.slot, p_item) where id = c.id returning equipment into c.equipment;
  return c.equipment;
end $function$
;

-- public.game_gather
CREATE OR REPLACE FUNCTION public.game_gather(p_char uuid, p_node integer, p_x real, p_z real)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; n game.nodes; lv int; req int; q int; it text; until timestamptz; gid text; cls game.classes;
begin
  c := game.ch(p_char);
  select * into n from game.nodes where id = p_node; if not found then raise exception 'Recurso inexistente'; end if;
  if sqrt((p_x - n.x) ^ 2 + (p_z - n.z) ^ 2) > 6 then raise exception 'Chegue mais perto do recurso'; end if;
  if sqrt((p_x - c.x) ^ 2 + (p_z - c.z) ^ 2) > 60 then raise exception 'Posição fora de sincronia, tente de novo'; end if;
  if c.last_gather > now() - interval '1.8 seconds' then raise exception 'Aguarde um instante'; end if;
  select depleted_until into until from game.node_state where node_id = p_node;
  if until > now() then raise exception 'Recurso esgotado, renasce em breve'; end if;
  lv := game.plvl(c.profs, 'coleta'); req := n.grade * 4;
  if lv < req then raise exception 'Requer Coleta nível % (você tem %)', req, lv; end if;
  if n.grade > 0 and not exists (select 1 from game.inventory i join game.items x on x.id = i.item_id where i.char_id = c.id and x.type = 'tool' and x.grade >= n.grade - 1) then
    raise exception 'Precisa de Kit de Coleta % ou melhor', (array['NG','D','C','B','A','S'])[n.grade]; end if;
  gid := lower((array['NG','D','C','B','A','S'])[n.grade + 1]);
  select * into cls from game.classes where id = c.class_id;
  q := 1 + floor(random() * 2)::int + case when lv >= req + 3 then 1 else 0 end + case when cls.bonus = 'coleta' then 1 + cls.rank else 0 end;
  it := n.type || '_' || gid;
  perform game.inv_add(c.id, it, q); perform game.add_prof(c.id, 'coleta', 8 * (n.grade + 1));
  update game.characters set last_gather = now() where id = c.id;
  insert into game.node_state values (p_node, now() + make_interval(secs => 50 + 12 * n.grade)) on conflict (node_id) do update set depleted_until = excluded.depleted_until;
  return jsonb_build_object('item', it, 'qty', q, 'xp', 8 * (n.grade + 1));
end $function$
;

-- public.game_gm
CREATE OR REPLACE FUNCTION public.game_gm(p_char uuid, p_cmd text, p_args jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; t game.characters; alvo text := nullif(p_args->>'alvo', ''); lv int; tid uuid;
begin
  c := game.ch(p_char);
  if not game.gm_ok(c) then raise exception 'Apenas GM'; end if;
  insert into game.gm_log (gm, cmd, args) values (c.id, p_cmd, p_args);
  if alvo is not null then select * into t from game.characters where lower(name) = lower(alvo); if not found then raise exception 'Jogador "%" não encontrado', alvo; end if; else t := c; end if;
  tid := t.id;
  case p_cmd
    when 'give' then
      if not exists (select 1 from game.items where id = p_args->>'item') then raise exception 'Item inexistente: %', p_args->>'item'; end if;
      perform game.inv_add(tid, p_args->>'item', greatest(1, coalesce((p_args->>'qtd')::int, 1)));
      return format('Entregue %s x %s para %s', coalesce(p_args->>'qtd', '1'), p_args->>'item', t.name);
    when 'aurum' then update game.characters set aurum = greatest(0, aurum + (p_args->>'qtd')::bigint) where id = tid; return 'Aurum ajustado para ' || t.name;
    when 'nivel' then lv := greatest(1, least(80, (p_args->>'nivel')::int)); update game.characters set level = lv, xp = 0 where id = tid; return t.name || ' agora é nível ' || lv;
    when 'prof' then lv := (p_args->>'nivel')::int; update game.characters set profs = jsonb_set(profs, array[p_args->>'prof'], to_jsonb(40 * lv * lv)) where id = tid; return 'Profissão ajustada';
    when 'classe' then
      if not exists (select 1 from game.classes where id = p_args->>'classe' and race = t.race and type = t.type) then raise exception 'Classe incompatível com a raça/tipo'; end if;
      update game.characters set class_id = p_args->>'classe' where id = tid; return 'Classe alterada';
    when 'karma' then update game.characters set karma = greatest(0, (p_args->>'qtd')::int) where id = tid; return 'Karma ajustado';
    when 'ban' then update game.accounts set banned = true where id = t.owner; insert into game.events (target, kind, data) values (tid, 'kick', '{}'); return t.name || ' banido';
    when 'desban' then update game.accounts set banned = false where id = t.owner; return 'Desbanido';
    when 'kick' then insert into game.events (target, kind, data) values (tid, 'kick', '{}'); return t.name || ' desconectado';
    when 'puxar' then insert into game.events (target, kind, data) values (tid, 'tp', jsonb_build_object('x', p_args->'x', 'z', p_args->'z')); return t.name || ' teleportado';
    when 'setgm' then update game.accounts set is_gm = coalesce((p_args->>'on')::boolean, true) where id = t.owner; return 'GM alterado para a conta de ' || t.name;
    when 'anuncio' then insert into game.chat (char_id, name, is_gm, kind, msg) values (c.id, c.name, true, 'anuncio', left(p_args->>'msg', 300)); return 'Anunciado';
    when 'reset_nos' then delete from game.node_state; return 'Todos os recursos renasceram';
    when 'info' then return format('%s | %s nv %s | aurum %s | karma %s | PvP %s | PK %s | profs %s', t.name, t.class_id, t.level, t.aurum, t.karma, t.pvp, t.pk, t.profs);
    else raise exception 'Comando desconhecido';
  end case;
end $function$
;

-- public.game_gm_edit
CREATE OR REPLACE FUNCTION public.game_gm_edit(p_char uuid, p_alvo text, p_race text, p_type text, p_gender text, p_class text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; t game.characters; k game.classes; nr text; nt text; nc text;
begin
  c := game.ch(p_char); if not game.gm_ok(c) then raise exception 'Apenas GM'; end if;
  insert into game.gm_log (gm, cmd, args) values (c.id, 'edit', jsonb_build_object('alvo', p_alvo, 'race', p_race, 'type', p_type, 'gender', p_gender, 'class', p_class));
  if nullif(p_alvo, '') is not null then select * into t from game.characters where lower(name) = lower(p_alvo); if not found then raise exception 'Jogador "%" não encontrado', p_alvo; end if; else t := c; end if;
  nr := t.race; nt := t.type; nc := t.class_id;
  if nullif(p_class, '') is not null then select * into k from game.classes where id = p_class; if not found then raise exception 'Classe inexistente'; end if; nr := k.race; nt := k.type; nc := k.id;
  else
    if nullif(p_race, '') is not null then if not exists (select 1 from game.classes where race = p_race) then raise exception 'Raça inexistente'; end if; nr := p_race; end if;
    if nullif(p_type, '') is not null then if p_type not in ('l','m') then raise exception 'Tipo inválido'; end if; nt := p_type; end if;
    if nr <> t.race or nt <> t.type then select id into nc from game.classes where race = nr and type = nt order by rank, id limit 1; if nc is null then raise exception 'Sem classe para essa raça e tipo'; end if; end if;
  end if;
  update game.characters set race = nr, type = nt, class_id = nc, gender = coalesce(nullif(p_gender, ''), gender) where id = t.id;
  return jsonb_build_object('name', t.name, 'race', nr, 'type', nt, 'class_id', nc, 'gender', coalesce(nullif(p_gender, ''), t.gender), 'self', t.id = c.id);
end $function$
;

-- public.game_kill
CREATE OR REPLACE FUNCTION public.game_kill(p_char uuid, p_mob_level integer, p_boss boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; ml int; gain bigint; pen real := 1; au int; drops jsonb := '{}'; gid text; ups int := 0; it text;
begin
  c := game.ch(p_char);
  if c.last_kill > now() - interval '0.7 seconds' then raise exception 'Aguarde'; end if;
  ml := greatest(1, least(80, least(p_mob_level, c.level + 12)));
  if ml < c.level - 5 then pen := greatest(0.1, 1 - (c.level - 5 - ml) * 0.15); end if;
  gain := round(game.need(ml) / (8 + 0.5 * ml) * pen * case when p_boss then 12 else 1 end);
  au := ml * 3 + floor(random() * ml * 5)::int; if p_boss then au := au * 10; end if;
  c.xp := c.xp + gain;
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  if c.level >= 80 then c.xp := least(c.xp, game.need(80)); end if;
  update game.characters set xp = c.xp, level = c.level, aurum = aurum + au, last_kill = now(), karma = greatest(0, karma - greatest(5, ml / 2)) where id = c.id;
  gid := lower((array['NG','D','C','B','A','S'])[(case when ml >= 76 then 5 when ml >= 61 then 4 when ml >= 52 then 3 when ml >= 40 then 2 when ml >= 20 then 1 else 0 end) + 1]);
  if random() < 0.75 or p_boss then perform game.inv_add(c.id, 'pele_' || gid, case when p_boss then 6 else 1 + floor(random() * 2)::int end); drops := drops || jsonb_build_object('pele_' || gid, 1); end if;
  if random() < 0.22 then it := (array['madeira','minerio','fibra'])[1 + floor(random() * 3)::int] || '_' || gid; perform game.inv_add(c.id, it, 1); drops := drops || jsonb_build_object(it, 1); end if;
  if ml >= 52 and (random() < 0.07 or p_boss) then perform game.inv_add(c.id, 'gema', 1); drops := drops || '{"gema":1}'; end if;
  if ml >= 76 and (random() < 0.035 or p_boss) then perform game.inv_add(c.id, 'fragmento', 1); drops := drops || '{"fragmento":1}'; end if;
  if p_boss then insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' derrotou um Chefe de nível ' || ml || '!'); end if;
  return jsonb_build_object('xp', gain, 'level', c.level, 'xp_now', c.xp, 'aurum', au, 'drops', drops, 'levelups', ups);
end $function$
;

-- public.game_kill2
CREATE OR REPLACE FUNCTION public.game_kill2(p_char uuid, p_mob_level integer, p_boss boolean, p_fam text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; ml int; gain bigint; pen real := 1; au bigint; drops jsonb := '{}'; gid text; ups int := 0; it text; bd game.boss_drops; uniq text := null; special boolean;
begin
  c := game.ch(p_char);
  if c.last_kill > now() - interval '0.7 seconds' then raise exception 'Aguarde'; end if;
  special := p_boss and exists (select 1 from game.boss_drops where fam = p_fam);
  ml := greatest(1, least(80, least(p_mob_level, c.level + 12)));
  if ml < c.level - 5 then pen := greatest(0.1, 1 - (c.level - 5 - ml) * 0.15); end if;
  gain := round(game.need(ml) / (8 + 0.5 * ml) * pen * case when p_boss then 12 else 1 end) * 50;
  au := (ml * 3 + floor(random() * ml * 5)::int) * 50; if p_boss then au := au * 10; end if;
  c.xp := c.xp + gain;
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  if c.level >= 80 then c.xp := least(c.xp, game.need(80)); end if;
  update game.characters set xp = c.xp, level = c.level, aurum = aurum + au, last_kill = now(), karma = greatest(0, karma - greatest(5, ml / 2)) where id = c.id;
  gid := lower((array['NG','D','C','B','A','S'])[(case when ml >= 76 then 5 when ml >= 61 then 4 when ml >= 52 then 3 when ml >= 40 then 2 when ml >= 20 then 1 else 0 end) + 1]);
  perform game.inv_add(c.id, 'pele_' || gid, case when p_boss then 6 else 1 + floor(random() * 2)::int end); drops := drops || jsonb_build_object('pele_' || gid, 1);
  if random() < 0.6 then it := (array['madeira','minerio','fibra'])[1 + floor(random() * 3)::int] || '_' || gid; perform game.inv_add(c.id, it, 1); drops := drops || jsonb_build_object(it, 1); end if;
  if ml >= 52 and (random() < 0.2 or p_boss) then perform game.inv_add(c.id, 'gema', 1); drops := drops || '{"gema":1}'; end if;
  if ml >= 76 and (random() < 0.1 or p_boss) then perform game.inv_add(c.id, 'fragmento', 1); drops := drops || '{"fragmento":1}'; end if;
  if exists (select 1 from game.items where id = 'tr_' || p_fam) and random() < 0.4 * (case when p_boss then 3 else 1 end) then
    perform game.inv_add(c.id, 'tr_' || p_fam, case when p_boss then 3 else 1 end); drops := drops || jsonb_build_object('tr_' || p_fam, case when p_boss then 3 else 1 end); end if;
  if random() < (case when p_boss then 0.6 else 0.025 end) then it := (case when random() < 0.3 then 'enc_arma_' else 'enc_arm_' end) || gid;
    perform game.inv_add(c.id, it, 1); drops := drops || jsonb_build_object(it, 1); end if;
  if special then
    for bd in select * from game.boss_drops where fam = p_fam loop
      if random() < bd.chance then perform game.inv_add(c.id, bd.item, bd.qty); drops := drops || jsonb_build_object(bd.item, bd.qty); if bd.chance < 1 then uniq := bd.item; end if; end if;
    end loop;
  end if;
  if p_boss then insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' derrotou um Chefe de nível ' || ml || '!' ||
     case when uniq is not null then ' Obteve o item único ' || (select name from game.items where id = uniq) || '!' else '' end); end if;
  return jsonb_build_object('xp', gain, 'level', c.level, 'xp_now', c.xp, 'aurum', au, 'drops', drops, 'levelups', ups, 'unique', uniq);
end $function$
;

-- public.game_kill3
CREATE OR REPLACE FUNCTION public.game_kill3(p_char uuid, p_mob_level integer, p_boss boolean, p_fam text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare r jsonb; cid uuid; pts int := case when p_boss then 25 else 1 end;
begin
  r := public.game_kill2(p_char, p_mob_level, p_boss, p_fam);
  select clan_id into cid from game.clan_members where char_id = p_char;
  if cid is not null then update game.clans set points = points + pts where id = cid; update game.clan_members set contrib = contrib + pts where char_id = p_char; r := r || jsonb_build_object('clan_pts', pts); end if;
  return r;
end $function$
;

-- public.game_kill4
CREATE OR REPLACE FUNCTION public.game_kill4(p_char uuid, p_fam text, p_x real, p_z real, p_spot text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; gm boolean; f game.mob_fams; z jsonb; secs real; lv int; sp jsonb; t game.cidades; key text; r jsonb;
begin
  c := game.ch(p_char);
  gm := game.gm_ok(c);
  select * into f from game.mob_fams where id = p_fam;
  if not found then raise exception 'Monstro desconhecido'; end if;
  secs := least(3600, extract(epoch from (now() - coalesce(c.pos_at, now() - interval '1 hour'))));
  if not gm and sqrt((p_x - c.x)^2 + (p_z - c.z)^2) > 70 + 14 * secs then
    insert into game.alertas (char_id, kind, data) values (c.id, 'abate_longe', jsonb_build_object('fam', p_fam, 'em', jsonb_build_array(p_x, p_z), 'pos', jsonb_build_array(c.x, c.z), 'segundos', round(secs)));
    return jsonb_build_object('recusado', 'Posição fora de sincronia');
  end if;
  z := game.zone_at(p_x, p_z);
  if z is null then raise exception 'Zona desconhecida'; end if;
  if not gm and (z->>'safe')::boolean then raise exception 'Não há monstros dentro da cidade'; end if;
  if not gm and f.band <> (z->>'band')::int then
    insert into game.alertas (char_id, kind, data) values (c.id, 'familia_fora', jsonb_build_object('fam', p_fam, 'band', f.band, 'zona', z));
    return jsonb_build_object('recusado', 'Este monstro não vive nesta região');
  end if;
  lv := (z->>'L')::int;
  if f.boss then
    key := null;
    if p_spot is not null then
      select * into t from game.cidades where id = split_part(p_spot, ':', 1);
      if found then
        select s into sp from jsonb_array_elements(t.spots) s where s->>'name' = substr(p_spot, length(t.id) + 2) limit 1;
        if sp is not null and sqrt((p_x - (sp->>'x')::real)^2 + (p_z - (sp->>'z')::real)^2) < 60 then
          key := p_spot; lv := (sp->>'lvl')::int;
        end if;
      end if;
    end if;
    if key is null and not gm then
      insert into game.alertas (char_id, kind, data) values (c.id, 'chefe_sem_ponto', jsonb_build_object('fam', p_fam, 'spot', p_spot, 'em', jsonb_build_array(p_x, p_z)));
      return jsonb_build_object('recusado', 'Chefe fora do seu ponto de caça');
    end if;
    if key is not null and not gm and coalesce((c.boss_cd->>key)::timestamptz, '-infinity') > now() - interval '290 seconds' then
      raise exception 'Este chefe ainda não voltou';
    end if;
    if key is not null then update game.characters set boss_cd = boss_cd || jsonb_build_object(key, now()) where id = c.id; end if;
  end if;
  r := public.game_kill3(p_char, lv, f.boss, p_fam);
  update game.characters set kills = kills || jsonb_build_object(p_fam, coalesce((kills->>p_fam)::int, 0) + 1) where id = c.id;
  return r || jsonb_build_object('L', lv);
end $function$
;

-- public.game_kill5
CREATE OR REPLACE FUNCTION public.game_kill5(p_char uuid, p_fam text, p_x real, p_z real, p_spot text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r jsonb; c game.characters; g uuid; pt game.parties; perto uuid[]; n int; soma numeric; xp_total numeric; ph_total numeric;
        m record; parte numeric; dono uuid; k text; q int; au_parte bigint; lv int; boss boolean; ups int; divisao jsonb := '[]'::jsonb;
begin
  perform game.ch(p_char);
  if not game.gm_ok(game.ch(p_char)) then
    declare mot text := game.ritmo_ok(p_char, p_fam);
    begin
      if mot is not null then return jsonb_build_object('recusado', mot); end if;
    end;
  end if;
  r := public.game_kill4(p_char, p_fam, p_x, p_z, p_spot);
  if r ? 'recusado' then return r; end if;
  select * into c from game.characters where id = p_char;
  lv := coalesce((r ->> 'L')::int, c.level);
  boss := coalesce((select f.boss from game.mob_fams f where f.id = p_fam), false);
  g := game.meu_grupo(c.id);
  if g is not null then
    select array_agg(pm.char_id order by pm.joined_at) into perto
      from game.party_members pm join game.characters o on o.id = pm.char_id
     where pm.party_id = g and (o.id = c.id or (sqrt((o.x - p_x)^2 + (o.z - p_z)^2) <= 60 and o.pos_at > now() - interval '2 minutes'));
  end if;
  n := coalesce(array_length(perto, 1), 1);
  if n <= 1 then
    update game.characters set ph = ph + game.ph_monstro(lv, boss) where id = c.id;
    return r || jsonb_build_object('ph', game.ph_monstro(lv, boss));
  end if;
  select * into pt from game.parties where id = g;
  select sum(level) into soma from game.characters where id = any (perto);
  xp_total := (r ->> 'xp')::numeric * (1 + 0.15 * (n - 1));
  ph_total := game.ph_monstro(lv, boss) * (1 + 0.15 * (n - 1));
  au_parte := ((r ->> 'aurum')::bigint / n);
  for m in select id, level, name from game.characters where id = any (perto) loop
    parte := xp_total * m.level / soma;
    if m.id = c.id then
      ups := game.xp_add(m.id, round(parte - (r ->> 'xp')::numeric)::bigint);
      update game.characters set aurum = aurum - ((r ->> 'aurum')::bigint - au_parte), ph = ph + round(ph_total * m.level / soma) where id = m.id;
    else
      ups := game.xp_add(m.id, round(parte)::bigint);
      update game.characters set aurum = aurum + au_parte, ph = ph + round(ph_total * m.level / soma) where id = m.id;
    end if;
    divisao := divisao || jsonb_build_object('id', m.id, 'nome', m.name, 'xp', round(parte), 'ph', round(ph_total * m.level / soma), 'aurum', au_parte, 'subiu', ups);
  end loop;
  if pt.loot = 'rodizio' and r ? 'drops' then
    dono := perto[1 + (pt.loot_idx % n)];
    update game.parties set loot_idx = loot_idx + 1 where id = g;
    if dono <> c.id then
      for k, q in select key, value::int from jsonb_each_text(r -> 'drops') loop
        if exists (select 1 from game.inventory where char_id = c.id and item_id = k and qty >= q) then
          perform game.inv_take(c.id, k, q);
          perform game.inv_add(dono, k, q);
        end if;
      end loop;
    end if;
    r := r || jsonb_build_object('itens_para', dono, 'itens_para_nome', (select name from game.characters where id = dono));
  end if;
  select xp, level into c.xp, c.level from game.characters where id = c.id;
  return r || jsonb_build_object('grupo', divisao, 'xp', round(xp_total * c.level / soma), 'xp_now', c.xp, 'level', c.level,
    'aurum', au_parte, 'ph', round(ph_total * c.level / soma));
end $function$
;

-- public.game_market_buy
CREATE OR REPLACE FUNCTION public.game_market_buy(p_char uuid, p_order bigint, p_qty integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; o game.market; cost bigint;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'O mercado fica nas cidades'; end if;
  select * into o from game.market where id = p_order for update; if not found then raise exception 'Oferta não existe mais'; end if;
  if o.seller = c.id then raise exception 'Essa oferta é sua'; end if;
  if p_qty < 1 or p_qty > o.qty then raise exception 'Quantidade inválida'; end if;
  cost := o.price * p_qty; if c.aurum < cost then raise exception 'Aurum insuficiente'; end if;
  update game.characters set aurum = aurum - cost where id = c.id;
  update game.characters set aurum = aurum + floor(cost * 0.96) where id = o.seller;
  perform game.inv_add(c.id, o.item_id, p_qty);
  if p_qty = o.qty then delete from game.market where id = o.id; else update game.market set qty = qty - p_qty where id = o.id; end if;
end $function$
;

-- public.game_market_cancel
CREATE OR REPLACE FUNCTION public.game_market_cancel(p_char uuid, p_order bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; o game.market;
begin
  c := game.ch(p_char);
  select * into o from game.market where id = p_order and seller = c.id for update; if not found then raise exception 'Oferta não encontrada'; end if;
  perform game.inv_add(c.id, o.item_id, o.qty); delete from game.market where id = o.id;
end $function$
;

-- public.game_market_list
CREATE OR REPLACE FUNCTION public.game_market_list()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'seller', m.seller_name, 'mine', ch.owner = auth.uid(), 'item', m.item_id, 'qty', m.qty, 'price', m.price) order by m.item_id, m.price), '[]'::jsonb)
  from (select * from game.market order by created_at desc limit 400) m join game.characters ch on ch.id = m.seller
$function$
;

-- public.game_market_sell
CREATE OR REPLACE FUNCTION public.game_market_sell(p_char uuid, p_item text, p_qty integer, p_price bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'O mercado fica nas cidades'; end if;
  if p_qty < 1 or p_price < 1 or p_price > 1000000000 then raise exception 'Valores inválidos'; end if;
  if (select count(*) from game.market where seller = c.id) >= 20 then raise exception 'Limite de 20 ofertas'; end if;
  perform game.inv_take(c.id, p_item, p_qty);
  insert into game.market (seller, seller_name, item_id, qty, price) values (c.id, c.name, p_item, p_qty, p_price);
end $function$
;

-- public.game_npc_sell
CREATE OR REPLACE FUNCTION public.game_npc_sell(p_char uuid, p_item text, p_qty integer)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; it game.items; pr bigint;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'Venda ao mercador nas cidades'; end if;
  select * into it from game.items where id = p_item; if not found or p_qty < 1 then raise exception 'Inválido'; end if;
  pr := round((case it.type when 'raw' then 3 when 'refined' then 9 when 'tool' then 40 when 'potion' then 6 when 'scroll' then 20 when 'special' then 400 else 120 end) * power(2.2, it.grade));
  perform game.inv_take(c.id, p_item, p_qty);
  update game.characters set aurum = aurum + pr * p_qty where id = c.id;
  return pr * p_qty;
end $function$
;

-- public.game_party_answer
CREATE OR REPLACE FUNCTION public.game_party_answer(p_char uuid, p_party uuid, p_accept boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; n int;
begin
  c := game.ch(p_char);
  if not exists (select 1 from game.party_invites where party_id = p_party and char_id = c.id and created_at > now() - interval '2 minutes') then
    raise exception 'Convite expirado';
  end if;
  delete from game.party_invites where char_id = c.id;
  if not p_accept then return jsonb_build_object('ok', true); end if;
  if game.meu_grupo(c.id) is not null then raise exception 'Você já está em um grupo'; end if;
  select count(*) into n from game.party_members where party_id = p_party;
  if n >= 9 then raise exception 'O grupo está cheio'; end if;
  insert into game.party_members (char_id, party_id) values (c.id, p_party);
  return public.game_party_info(p_char);
end $function$
;

-- public.game_party_info
CREATE OR REPLACE FUNCTION public.game_party_info(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; g uuid;
begin
  c := game.ch(p_char);
  g := game.meu_grupo(c.id);
  return jsonb_build_object(
    'grupo', g,
    'lider', (select leader from game.parties where id = g),
    'loot', (select loot from game.parties where id = g),
    'membros', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'name', m.name, 'level', m.level, 'class_id', m.class_id, 'race', m.race,
        'hp', m.hp, 'mp', m.mp, 'x', m.x, 'z', m.z) order by pm.joined_at)
      from game.party_members pm join game.characters m on m.id = pm.char_id where pm.party_id = g), '[]'::jsonb),
    'convites', coalesce((select jsonb_agg(jsonb_build_object('grupo', i.party_id, 'de', f.name))
      from game.party_invites i join game.characters f on f.id = i.from_char
      where i.char_id = c.id and i.created_at > now() - interval '2 minutes'), '[]'::jsonb));
end $function$
;

-- public.game_party_invite
CREATE OR REPLACE FUNCTION public.game_party_invite(p_char uuid, p_name text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; alvo game.characters; g uuid; n int;
begin
  c := game.ch(p_char);
  select * into alvo from game.characters where lower(name) = lower(trim(p_name));
  if not found then raise exception 'Personagem não encontrado'; end if;
  if alvo.id = c.id then raise exception 'Você não pode se convidar'; end if;
  if game.meu_grupo(alvo.id) is not null then raise exception '% já está em um grupo', alvo.name; end if;
  g := game.meu_grupo(c.id);
  if g is null then
    insert into game.parties (leader) values (c.id) returning id into g;
    insert into game.party_members (char_id, party_id) values (c.id, g);
  elsif (select leader from game.parties where id = g) <> c.id then
    raise exception 'Só o líder convida';
  end if;
  select count(*) into n from game.party_members where party_id = g;
  if n >= 9 then raise exception 'O grupo já tem 9 membros'; end if;
  delete from game.party_invites where created_at < now() - interval '2 minutes';
  insert into game.party_invites (party_id, char_id, from_char) values (g, alvo.id, c.id)
    on conflict (party_id, char_id) do update set created_at = now();
  return jsonb_build_object('grupo', g, 'convidado', alvo.id, 'nome', alvo.name);
end $function$
;

-- public.game_party_kick
CREATE OR REPLACE FUNCTION public.game_party_kick(p_char uuid, p_target uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; g uuid;
begin
  c := game.ch(p_char);
  g := game.meu_grupo(c.id);
  if g is null or (select leader from game.parties where id = g) <> c.id then raise exception 'Só o líder expulsa'; end if;
  if p_target = c.id then raise exception 'Use sair do grupo'; end if;
  delete from game.party_members where char_id = p_target and party_id = g;
  if (select count(*) from game.party_members where party_id = g) < 2 then delete from game.parties where id = g; end if;
  return jsonb_build_object('ok', true);
end $function$
;

-- public.game_party_leave
CREATE OR REPLACE FUNCTION public.game_party_leave(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; g uuid; novo uuid;
begin
  c := game.ch(p_char);
  g := game.meu_grupo(c.id);
  if g is null then return jsonb_build_object('ok', true); end if;
  delete from game.party_members where char_id = c.id;
  select char_id into novo from game.party_members where party_id = g order by joined_at limit 1;
  if novo is null or (select count(*) from game.party_members where party_id = g) < 2 then
    delete from game.parties where id = g;
  elsif (select leader from game.parties where id = g) = c.id then
    update game.parties set leader = novo where id = g;
  end if;
  return jsonb_build_object('ok', true);
end $function$
;

-- public.game_party_loot
CREATE OR REPLACE FUNCTION public.game_party_loot(p_char uuid, p_mode text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; g uuid;
begin
  c := game.ch(p_char);
  g := game.meu_grupo(c.id);
  if g is null or (select leader from game.parties where id = g) <> c.id then raise exception 'Só o líder escolhe a divisão'; end if;
  if p_mode not in ('livre', 'rodizio') then raise exception 'Modo inválido'; end if;
  update game.parties set loot = p_mode where id = g;
  return jsonb_build_object('loot', p_mode);
end $function$
;

-- public.game_pvp
CREATE OR REPLACE FUNCTION public.game_pvp(p_char uuid, p_target uuid, p_mult real)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; t game.characters; pa jsonb; pt jsonb; atk real; def real; dmg int; killed boolean := false; is_pk boolean := false; tflag boolean;
begin
  c := game.ch(p_char);
  select * into t from game.characters where id = p_target; if not found then raise exception 'Alvo inválido'; end if;
  if t.id = c.id then raise exception 'Você não pode se atacar'; end if;
  if c.last_pvp > now() - interval '0.4 seconds' then raise exception 'Aguarde'; end if;
  if t.hp <= 0 then raise exception 'O alvo já caiu'; end if;
  if game.in_safe(c.x, c.z) or game.in_safe(t.x, t.z) then raise exception 'PvP proibido dentro das cidades'; end if;
  if sqrt((c.x - t.x) ^ 2 + (c.z - t.z) ^ 2) > 45 then raise exception 'Alvo longe demais'; end if;
  tflag := t.karma > 0 or coalesce(t.flag_until > now(), false);
  pa := game.power(c); pt := game.power(t);
  atk := (pa->>'atk')::real; def := case when (pa->>'magic')::boolean then (pt->>'mdef')::real else (pt->>'pdef')::real end;
  dmg := greatest(1, round(atk * greatest(0.5, least(5, p_mult)) * atk / (atk + def * 0.5) * 0.5 * (0.9 + random() * 0.2) * case when random() < 0.08 then 1.8 else 1 end));
  update game.characters set hp = greatest(0, hp - dmg) where id = t.id returning hp into t.hp;
  if not tflag and c.karma = 0 then update game.characters set flag_until = now() + interval '30 seconds' where id = c.id; end if;
  update game.characters set last_pvp = now() where id = c.id;
  if t.hp <= 0 then
    killed := true;
    if tflag then update game.characters set pvp = pvp + 1 where id = c.id;
    else is_pk := true; update game.characters set pk = pk + 1, karma = karma + 240 + 60 * c.pk, flag_until = null where id = c.id; end if;
    insert into game.events (target, kind, data) values (t.id, 'killed', jsonb_build_object('by', c.name, 'pk', is_pk));
    insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || case when is_pk then ' cometeu PK contra ' else ' venceu ' end || t.name || case when is_pk then '!' else ' em PvP.' end);
  else
    insert into game.events (target, kind, data) values (t.id, 'hit', jsonb_build_object('by', c.name, 'by_id', c.id, 'dmg', dmg, 'hp', t.hp));
  end if;
  select * into c from game.characters where id = c.id;
  return jsonb_build_object('dmg', dmg, 'target_hp', t.hp, 'killed', killed, 'pk', is_pk, 'karma', c.karma, 'flag_until', c.flag_until, 'pvp', c.pvp, 'pk_count', c.pk);
end $function$
;

-- public.game_pvp2
CREATE OR REPLACE FUNCTION public.game_pvp2(p_char uuid, p_target uuid, p_skill text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; t game.characters; w game.items; pa jsonb; pt jsonb; atk real; def real; mult real := 1.0;
  dmg int; killed boolean := false; is_pk boolean := false; tflag boolean; dist real; alcance real; crit boolean;
begin
  c := game.ch(p_char);
  if p_target = c.id then return jsonb_build_object('recusado', 'Você não pode se atacar'); end if;
  -- trava as duas linhas sempre na mesma ordem (evita impasse e golpes simultâneos duplicados)
  perform 1 from game.characters where id in (c.id, p_target) order by id for update;
  select * into c from game.characters where id = c.id;
  select * into t from game.characters where id = p_target;
  if not found then return jsonb_build_object('recusado', 'Alvo inválido'); end if;
  if c.hp <= 0 then return jsonb_build_object('recusado', 'Você caiu'); end if;
  if t.hp <= 0 then return jsonb_build_object('recusado', 'O alvo já caiu'); end if;
  if c.last_pvp > now() - interval '800 milliseconds' then
    insert into game.alertas (char_id, kind, data) values (c.id, 'ritmo_pvp', jsonb_build_object('alvo', t.id));
    return jsonb_build_object('recusado', 'Golpes rápidos demais');
  end if;
  if coalesce(c.pos_at, '-infinity') < now() - interval '10 seconds' or coalesce(t.pos_at, '-infinity') < now() - interval '10 seconds' then
    return jsonb_build_object('recusado', 'Posição desatualizada');
  end if;
  if game.in_safe(c.x, c.z) or game.in_safe(t.x, t.z) then return jsonb_build_object('recusado', 'Zona de paz'); end if;
  select * into w from game.items where id = c.equipment->>'arma';
  alcance := case when coalesce(w.kind, '') in ('arco', 'cajado', 'cetro') or c.type = 'm' then 32 else 7 end;
  dist := sqrt((c.x - t.x) ^ 2 + (c.z - t.z) ^ 2);
  if dist > alcance then return jsonb_build_object('recusado', 'Alvo longe demais', 'dist', round(dist), 'alcance', alcance); end if;
  if p_skill is not null and p_skill <> '' then
    if not (coalesce(c.skills, '{}'::jsonb) ? p_skill) then return jsonb_build_object('recusado', 'Habilidade não aprendida'); end if;
    if exists (select 1 from game.pvp_cd where char_id = c.id and skill = p_skill and ate > now()) then
      return jsonb_build_object('recusado', 'Habilidade em recarga');
    end if;
    insert into game.pvp_cd (char_id, skill, ate) values (c.id, p_skill, now() + interval '3 seconds')
      on conflict (char_id, skill) do update set ate = excluded.ate;
    mult := 1.6;
  end if;
  tflag := t.karma > 0 or coalesce(t.flag_until > now(), false);
  pa := game.power(c); pt := game.power(t);
  atk := (pa->>'atk')::real;
  def := case when (pa->>'magic')::boolean then (pt->>'mdef')::real else (pt->>'pdef')::real end;
  crit := random() < 0.08;
  dmg := greatest(1, round(atk * mult * atk / (atk + def * 0.5) * 0.5 * (0.9 + random() * 0.2) * case when crit then 1.8 else 1 end));
  update game.characters set hp = greatest(0, hp - dmg), hit_pvp_at = now() where id = t.id returning hp into t.hp;
  if not tflag and c.karma = 0 then update game.characters set flag_until = now() + interval '30 seconds' where id = c.id; end if;
  update game.characters set last_pvp = now() where id = c.id;
  if t.hp <= 0 then
    killed := true;
    if tflag then update game.characters set pvp = pvp + 1 where id = c.id;
    else is_pk := true; update game.characters set pk = pk + 1, karma = karma + 240 + 60 * c.pk, flag_until = null where id = c.id; end if;
    insert into game.events (target, kind, data) values (t.id, 'killed', jsonb_build_object('by', c.name, 'pk', is_pk));
    insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || case when is_pk then ' cometeu PK contra ' else ' venceu ' end || t.name || case when is_pk then '!' else ' em PvP.' end);
  else
    insert into game.events (target, kind, data) values (t.id, 'hit', jsonb_build_object('by', c.name, 'by_id', c.id, 'dmg', dmg, 'hp', t.hp));
  end if;
  select * into c from game.characters where id = c.id;
  return jsonb_build_object('dmg', dmg, 'crit', crit, 'target_hp', t.hp, 'target_max', (pt->>'hp')::real, 'killed', killed, 'pk', is_pk,
    'karma', c.karma, 'flag_until', c.flag_until, 'pvp', c.pvp, 'pk_count', c.pk);
end $function$
;

-- public.game_quest_accept
CREATE OR REPLACE FUNCTION public.game_quest_accept(p_char uuid, p_quest text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; qq game.quests; fam text;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest;
  if not found then raise exception 'Missão inexistente'; end if;
  fam := qq.goal->>'fam';
  update game.characters set qbase = qbase || jsonb_build_object(p_quest, jsonb_build_object('n', coalesce((kills->>fam)::int, 0), 'at', now())) where id = c.id;
  return jsonb_build_object('ok', true, 'base', coalesce((c.kills->>fam)::int, 0));
end $function$
;

-- public.game_quest_done
CREATE OR REPLACE FUNCTION public.game_quest_done(p_char uuid, p_quest text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; qq game.quests; k text; v int; ups int := 0; daily boolean; today text := ((now() at time zone 'America/Fortaleza')::date)::text;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest; if not found then raise exception 'Missão inexistente'; end if;
  daily := coalesce((qq.goal->>'daily')::boolean, false);
  if daily and c.quests->>p_quest = today then raise exception 'Missão diária já concluída hoje'; end if;
  if not daily and c.quests ? p_quest then raise exception 'Missão já concluída'; end if;
  if c.level < qq.min_level then raise exception 'Requer nível %', qq.min_level; end if;
  if qq.prereq is not null and not (c.quests ? qq.prereq) then raise exception 'Conclua a missão anterior primeiro'; end if;
  if qq.goal->>'type' = 'turnin' then
    for k, v in select key, value::int from jsonb_each_text(qq.goal->'items') loop perform game.inv_take(c.id, k, v); end loop;
  end if;
  c.xp := c.xp + coalesce((qq.reward->>'xp')::bigint, 0) * 50;
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  if c.level >= 80 then c.xp := least(c.xp, game.need(80)); end if;
  update game.characters set xp = c.xp, level = c.level, aurum = aurum + coalesce((qq.reward->>'aurum')::bigint, 0) * 50, quests = quests || jsonb_build_object(p_quest, case when daily then to_jsonb(today) else 'true'::jsonb end) where id = c.id;
  for k, v in select key, value::int from jsonb_each_text(coalesce(qq.reward->'items', '{}')) loop perform game.inv_add(c.id, k, v); end loop;
  return jsonb_build_object('level', c.level, 'xp_now', c.xp, 'levelups', ups, 'reward', qq.reward);
end $function$
;

-- public.game_quest_done2
CREATE OR REPLACE FUNCTION public.game_quest_done2(p_char uuid, p_quest text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; qq game.quests; typ text; fam text; need int; have int; t game.cidades; z jsonb;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest;
  if not found then raise exception 'Missão inexistente'; end if;
  typ := qq.goal->>'type'; fam := qq.goal->>'fam';
  if typ in ('kill', 'boss') then
    if not (c.qbase ? p_quest) then raise exception 'Aceite a missão primeiro'; end if;
    need := case when typ = 'boss' then 1 else coalesce((qq.goal->>'n')::int, 1) end;
    have := coalesce((c.kills->>fam)::int, 0) - coalesce((c.qbase->p_quest->>'n')::int, 0);
    if have < need then raise exception 'Faltam % de %', need - have, need; end if;
  elsif typ = 'reach' then
    select * into t from game.cidades where id = qq.goal->>'town';
    if found then
      z := game.zone_at(c.x, c.z);
      if z->>'id' <> t.id or (z->>'dist')::real > 220 then raise exception 'Chegue a %', t.name; end if;
    end if;
  end if;
  update game.characters set qbase = qbase - p_quest where id = c.id;
  return public.game_quest_done(p_char, p_quest);
end $function$
;

-- public.game_save
CREATE OR REPLACE FUNCTION public.game_save(p_char uuid, p_x real, p_z real, p_hp real, p_mp real)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters;
begin
  c := game.ch(p_char);
  update game.characters set x = greatest(5, least(2995, p_x)), z = greatest(5, least(2995, p_z)), hp = greatest(0, p_hp), mp = greatest(0, p_mp) where id = c.id;
end $function$
;

-- public.game_save2
CREATE OR REPLACE FUNCTION public.game_save2(p_char uuid, p_x real, p_z real, p_hp real, p_mp real)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; gm boolean; mx jsonb; secs real; dist real; allow real; nx real; nz real; via_portal boolean;
begin
  c := game.ch(p_char);
  gm := game.gm_ok(c);
  nx := greatest(5, least(2995, p_x)); nz := greatest(5, least(2995, p_z));
  secs := least(3600, extract(epoch from (now() - coalesce(c.pos_at, now() - interval '1 hour'))));
  dist := sqrt((nx - c.x)^2 + (nz - c.z)^2);
  allow := 40 + 14 * secs;
  if not gm and dist > allow then
    -- redemoinhos: saída perto da origem e chegada perto do destino
    select exists (select 1 from game.portais p where
      sqrt((c.x - p.ax)^2 + (c.z - p.az)^2) < 40 + 14 * secs and sqrt((nx - p.bx)^2 + (nz - p.bz)^2) < 40 + 14 * secs) into via_portal;
    if not via_portal then
      insert into game.alertas (char_id, kind, data) values (c.id, 'movimento', jsonb_build_object('de', jsonb_build_array(c.x, c.z), 'para', jsonb_build_array(nx, nz), 'dist', round(dist), 'segundos', round(secs)));
      update game.characters set pos_at = now() where id = c.id;
      return jsonb_build_object('ok', false, 'motivo', 'movimento', 'x', c.x, 'z', c.z);
    end if;
  end if;
  mx := game.max_hpmp(c);
  update game.characters set x = nx, z = nz, pos_at = now(),
    hp = greatest(0, least(p_hp, ((mx->>'hp')::real) * 1.15 + 50,
      case when c.hit_pvp_at > now() - interval '20 seconds' then c.hp + ((mx->>'hp')::real) * 0.01 * greatest(1, secs) else 1e9 end)),
    mp = greatest(0, least(p_mp, ((mx->>'mp')::real) * 1.15 + 50))
  where id = c.id;
  return jsonb_build_object('ok', true);
end $function$
;

-- public.game_shop_buy
CREATE OR REPLACE FUNCTION public.game_shop_buy(p_char uuid, p_item text, p_qty integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; pr int;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'A loja fica nas cidades'; end if;
  select price into pr from game.shop where item_id = p_item; if not found then raise exception 'Item não vendido aqui'; end if;
  if p_qty < 1 or p_qty > 500 then raise exception 'Quantidade inválida'; end if;
  if c.aurum < pr * p_qty then raise exception 'Aurum insuficiente'; end if;
  update game.characters set aurum = aurum - pr * p_qty where id = c.id;
  perform game.inv_add(c.id, p_item, p_qty);
end $function$
;

-- public.game_skill_learn
CREATE OR REPLACE FUNCTION public.game_skill_learn(p_char uuid, p_skill text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c game.characters; s game.skills_v2; atual int; prox jsonb;
begin
  c := game.ch(p_char);
  select * into s from game.skills_v2 where id = p_skill;
  if not found then raise exception 'Habilidade inexistente'; end if;
  if not (s.class_id = any (game.cadeia_v2(game.classe_v2(c)))) then raise exception 'Essa habilidade não é da sua classe'; end if;
  atual := coalesce((c.skills ->> s.id)::int, 0);
  if atual >= s.nivel_max then raise exception 'Habilidade já está no nível máximo'; end if;
  prox := s.tabela -> atual;
  if c.level < (prox ->> 'lv')::int then raise exception 'Requer nível %', (prox ->> 'lv'); end if;
  if c.ph < (prox ->> 'ph')::bigint then raise exception 'Faltam % PH', (prox ->> 'ph')::bigint - c.ph; end if;
  if c.aurum < (prox ->> 'au')::bigint then raise exception 'Faltam % de aurum', (prox ->> 'au')::bigint - c.aurum; end if;
  if s.livro and atual = 0 and exists (select 1 from game.items where id = 'tomo_tecnica') then
    if not exists (select 1 from game.inventory where char_id = c.id and item_id = 'tomo_tecnica' and qty > 0) then
      raise exception 'Precisa de um Tomo de Técnica';
    end if;
    perform game.inv_take(c.id, 'tomo_tecnica', 1);
  end if;
  update game.characters set ph = ph - (prox ->> 'ph')::bigint, aurum = aurum - (prox ->> 'au')::bigint,
    skills = skills || jsonb_build_object(s.id, atual + 1) where id = c.id;
  return jsonb_build_object('skill', s.id, 'nivel', atual + 1, 'ph', c.ph - (prox ->> 'ph')::bigint, 'aurum', c.aurum - (prox ->> 'au')::bigint);
end $function$
;

-- public.game_state
CREATE OR REPLACE FUNCTION public.game_state(p_char uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters;
begin
  c := game.ch(p_char);
  return jsonb_build_object('char', to_jsonb(c) - 'owner' - 'last_gather' - 'last_kill' - 'last_chat' - 'last_pvp' || jsonb_build_object('is_gm', game.gm_ok(c)),
    'inventory', coalesce((select jsonb_object_agg(item_id, qty) from game.inventory where char_id = c.id), '{}'::jsonb),
    'depleted', coalesce((select jsonb_object_agg(node_id, extract(epoch from depleted_until) * 1000) from game.node_state where depleted_until > now()), '{}'::jsonb));
end $function$
;

-- public.game_teleport
CREATE OR REPLACE FUNCTION public.game_teleport(p_char uuid, p_dest text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; d game.teleports; gm boolean;
begin
  c := game.ch(p_char); gm := game.gm_ok(c);
  select * into d from game.teleports where id = p_dest; if not found then raise exception 'Destino inválido'; end if;
  if not gm and not game.in_safe(c.x, c.z) then raise exception 'Use o Guardião do Portal em uma cidade'; end if;
  if not gm and c.aurum < d.cost then raise exception 'Aurum insuficiente (custa %)', d.cost; end if;
  update game.characters set aurum = aurum - case when gm then 0 else d.cost end, x = d.x, z = d.z where id = c.id;
  return jsonb_build_object('x', d.x, 'z', d.z, 'cost', case when gm then 0 else d.cost end, 'name', d.name);
end $function$
;

-- public.game_unequip
CREATE OR REPLACE FUNCTION public.game_unequip(p_char uuid, p_slot text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; old text;
begin
  c := game.ch(p_char); old := c.equipment->>p_slot; if old is null then raise exception 'Nada equipado'; end if;
  perform game.inv_add(c.id, old, 1);
  update game.characters set equipment = equipment - p_slot where id = c.id returning equipment into c.equipment;
  return c.equipment;
end $function$
;

-- public.game_use
CREATE OR REPLACE FUNCTION public.game_use(p_char uuid, p_item text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'game', 'public'
AS $function$
declare c game.characters; it game.items; t game.towns;
begin
  c := game.ch(p_char);
  select * into it from game.items where id = p_item and type in ('potion', 'scroll'); if not found then raise exception 'Item não utilizável'; end if;
  perform game.inv_take(c.id, p_item, 1);
  if it.type = 'scroll' then
    t := game.nearest_town(c.x, c.z);
    update game.characters set x = t.x + random() * 8 - 4, z = t.z + 25 + random() * 4 where id = c.id returning x, z into c.x, c.z;
    return jsonb_build_object('tp', true, 'x', c.x, 'z', c.z, 'town', t.name);
  end if;
  return it.data->'stats';
end $function$
;

