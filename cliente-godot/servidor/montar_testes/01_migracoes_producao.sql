-- Projeto de testes: 13 migrações do jogo na produção (lidas em 28/11/2026), na ordem.
-- Rodar no projeto de TESTES. Gatilhos desligados durante a carga, como no D45.
set session_replication_role = replica;

-- ===== 20261111005944 game_schema =====
-- ===== Reinos de Aurora 3D — servidor =====
create schema if not exists game;

create table if not exists game.races (race text, type text, hp real, mp real, patk real, matk real, pdef real, mdef real, primary key (race, type));
create table if not exists game.classes (id text primary key, name text not null, race text not null, type text not null, rank int not null, parent text, arch text not null, bonus text);
create table if not exists game.items (id text primary key, name text not null, grade int not null, type text not null, slot text, kind text, data jsonb not null default '{}');
create table if not exists game.recipes (id text primary key, out_item text not null references game.items(id), out_qty int not null, station text not null, prof text not null, grade int not null, inputs jsonb not null, xp int not null);
create table if not exists game.nodes (id int primary key, x real not null, z real not null, type text not null, grade int not null);
create table if not exists game.node_state (node_id int primary key references game.nodes(id) on delete cascade, depleted_until timestamptz not null);
create table if not exists game.towns (idx int primary key, id text unique, name text not null, x real not null, z real not null, lvl_min int, lvl_max int);
create table if not exists game.teleports (id text primary key, name text not null, x real not null, z real not null, lvl int not null, cost int not null);
create table if not exists game.shop (item_id text primary key references game.items(id), price int not null);

create table if not exists game.accounts (
  id uuid primary key references auth.users(id) on delete cascade, username text not null unique,
  is_gm boolean not null default false, banned boolean not null default false, created_at timestamptz default now());

create table if not exists game.characters (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references game.accounts(id) on delete cascade,
  name text not null, race text not null, type text not null, gender text not null default 'm',
  hair int not null default 0, hair_color int not null default 0, skin int not null default 0, face int not null default 0,
  class_id text not null references game.classes(id), level int not null default 1, xp bigint not null default 0,
  hp real not null default 100, mp real not null default 50, x real not null default 1500, z real not null default 2575,
  aurum bigint not null default 300, karma int not null default 0, pvp int not null default 0, pk int not null default 0,
  flag_until timestamptz, profs jsonb not null default '{}', equipment jsonb not null default '{}',
  last_gather timestamptz, last_kill timestamptz, last_chat timestamptz, last_pvp timestamptz,
  created_at timestamptz not null default now());
create unique index if not exists characters_name_lower on game.characters (lower(name));
create index if not exists characters_owner on game.characters (owner);

create table if not exists game.inventory (char_id uuid references game.characters(id) on delete cascade, item_id text references game.items(id), qty int not null check (qty > 0), primary key (char_id, item_id));
create table if not exists game.chat (id bigserial primary key, char_id uuid, name text not null, is_gm boolean default false, kind text not null default 'chat', msg text not null, data jsonb, created_at timestamptz default now());
create table if not exists game.events (id bigserial primary key, target uuid not null, kind text not null, data jsonb, created_at timestamptz default now());
create index if not exists events_target on game.events (target, id);
create table if not exists game.market (id bigserial primary key, seller uuid not null references game.characters(id) on delete cascade, seller_name text not null, item_id text not null references game.items(id), qty int not null check (qty > 0), price bigint not null check (price > 0), created_at timestamptz default now());
create table if not exists game.gm_log (id bigserial primary key, gm uuid, cmd text, args jsonb, created_at timestamptz default now());

do $$ declare t text; begin
  for t in select tablename from pg_tables where schemaname = 'game' loop execute format('alter table game.%I enable row level security', t); end loop;
end $$;
revoke all on all tables in schema game from anon, authenticated;
grant usage on schema game to authenticated;

create or replace function game.my_char_ids() returns setof uuid language sql stable security definer set search_path = game, public as $$
  select id from game.characters where owner = auth.uid()
$$;
grant execute on function game.my_char_ids() to authenticated;

grant select on game.chat, game.node_state, game.events to authenticated;
drop policy if exists chat_read on game.chat;
create policy chat_read on game.chat for select to authenticated using (created_at > now() - interval '1 day');
drop policy if exists node_read on game.node_state;
create policy node_read on game.node_state for select to authenticated using (true);
drop policy if exists ev_read on game.events;
create policy ev_read on game.events for select to authenticated using (target in (select game.my_char_ids()));
do $$ begin
  begin alter publication supabase_realtime add table game.chat; exception when others then null; end;
  begin alter publication supabase_realtime add table game.node_state; exception when others then null; end;
  begin alter publication supabase_realtime add table game.events; exception when others then null; end;
end $$;

create or replace function game.acct() returns game.accounts language plpgsql stable security definer set search_path = game, public as $$
declare a game.accounts;
begin
  select * into a from game.accounts where id = auth.uid();
  if not found then raise exception 'Conta não encontrada'; end if;
  if a.banned then raise exception 'Esta conta está banida'; end if;
  return a;
end $$;

create or replace function game.ch(p_char uuid) returns game.characters language plpgsql security definer set search_path = game, public as $$
declare c game.characters; a game.accounts;
begin
  a := game.acct();
  select * into c from game.characters where id = p_char and owner = a.id;
  if not found then raise exception 'Personagem inválido'; end if;
  return c;
end $$;

create or replace function game.need(l int) returns bigint language sql immutable as $$ select round(50 * power(l, 2.4))::bigint $$;
create or replace function game.plvl(p jsonb, k text) returns int language sql immutable as $$ select floor(sqrt(coalesce((p->>k)::numeric, 0) / 40))::int $$;
create or replace function game.gm_ok(c game.characters) returns boolean language sql stable security definer set search_path = game, public as $$ select coalesce((select is_gm from game.accounts where id = c.owner), false) $$;

create or replace function game.inv_add(p_char uuid, p_item text, p_qty int) returns void language sql security definer set search_path = game, public as $$
  insert into game.inventory values (p_char, p_item, p_qty) on conflict (char_id, item_id) do update set qty = game.inventory.qty + excluded.qty
$$;
create or replace function game.inv_take(p_char uuid, p_item text, p_qty int) returns void language plpgsql security definer set search_path = game, public as $$
declare have int;
begin
  select qty into have from game.inventory where char_id = p_char and item_id = p_item for update;
  if coalesce(have, 0) < p_qty then raise exception 'Faltam itens: % (tem %, precisa %)', (select name from game.items where id = p_item), coalesce(have, 0), p_qty; end if;
  if have = p_qty then delete from game.inventory where char_id = p_char and item_id = p_item;
  else update game.inventory set qty = qty - p_qty where char_id = p_char and item_id = p_item; end if;
end $$;
create or replace function game.add_prof(p_char uuid, k text, v int) returns void language sql security definer set search_path = game, public as $$
  update game.characters set profs = jsonb_set(profs, array[k], to_jsonb(coalesce((profs->>k)::int, 0) + v)) where id = p_char
$$;
create or replace function game.nearest_town(px real, pz real) returns game.towns language sql stable security definer set search_path = game, public as $$
  select * from game.towns order by (x - px) ^ 2 + (z - pz) ^ 2 limit 1
$$;
create or replace function game.in_safe(px real, pz real) returns boolean language sql stable security definer set search_path = game, public as $$
  select exists (select 1 from game.towns where (x - px) ^ 2 + (z - pz) ^ 2 < 70 * 70)
$$;

create or replace function game.power(c game.characters) returns jsonb language plpgsql stable security definer set search_path = game, public as $$
declare r game.races; cl game.classes; w game.items; a game.items; f real; rm real; magic boolean; patk real; matk real; pdef real; mdef real; hp real;
begin
  select * into r from game.races where race = c.race and type = c.type;
  select * into cl from game.classes where id = c.class_id;
  select * into w from game.items where id = c.equipment->>'arma';
  select * into a from game.items where id = c.equipment->>'armadura';
  f := power(1.05, c.level - 1); rm := (array[1, 1.1, 1.25, 1.45])[cl.rank + 1];
  magic := coalesce(w.kind = 'cajado', c.type = 'm');
  patk := (r.patk + coalesce((w.data->'stats'->>'patk')::real, 0)) * f * rm;
  matk := (r.matk + coalesce((w.data->'stats'->>'matk')::real, 0)) * f * rm * (1 + coalesce((a.data->'stats'->>'matkPct')::real, 0));
  pdef := (r.pdef + coalesce((a.data->'stats'->>'pdef')::real, 0)) * f;
  mdef := (r.mdef + coalesce((a.data->'stats'->>'mdef')::real, 0)) * f;
  hp := r.hp * f * (1 + 0.03 * cl.rank) + coalesce((a.data->'stats'->>'hp')::real, 0);
  return jsonb_build_object('magic', magic, 'atk', case when magic then matk else patk end, 'pdef', pdef, 'mdef', mdef, 'hp', hp);
end $$;

create or replace function game.on_new_user() returns trigger language plpgsql security definer set search_path = game, public as $$
begin
  insert into game.accounts (id, username) values (new.id, coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1)));
  return new;
end $$;
drop trigger if exists on_auth_user_created_game on auth.users;
create trigger on_auth_user_created_game after insert on auth.users for each row execute function game.on_new_user();
grant usage on schema game to supabase_auth_admin;
grant execute on function game.on_new_user() to supabase_auth_admin;
grant insert, select on game.accounts to supabase_auth_admin;

create or replace function public.game_chars() returns jsonb language plpgsql security definer set search_path = game, public as $$
declare a game.accounts;
begin
  a := game.acct();
  return jsonb_build_object('is_gm', a.is_gm, 'username', a.username, 'chars', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'race', race, 'type', type, 'gender', gender,
    'hair', hair, 'hair_color', hair_color, 'skin', skin, 'class_id', class_id, 'level', level, 'equipment', equipment) order by created_at) from game.characters where owner = a.id), '[]'::jsonb));
end $$;

create or replace function public.game_create_char(p_name text, p_race text, p_type text, p_gender text, p_hair int, p_hair_color int, p_skin int) returns uuid language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_delete_char(p_char uuid) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters;
begin c := game.ch(p_char); delete from game.characters where id = c.id; end $$;

create or replace function public.game_state(p_char uuid) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters;
begin
  c := game.ch(p_char);
  return jsonb_build_object('char', to_jsonb(c) - 'owner' - 'last_gather' - 'last_kill' - 'last_chat' - 'last_pvp' || jsonb_build_object('is_gm', game.gm_ok(c)),
    'inventory', coalesce((select jsonb_object_agg(item_id, qty) from game.inventory where char_id = c.id), '{}'::jsonb),
    'depleted', coalesce((select jsonb_object_agg(node_id, extract(epoch from depleted_until) * 1000) from game.node_state where depleted_until > now()), '{}'::jsonb));
end $$;

create or replace function public.game_save(p_char uuid, p_x real, p_z real, p_hp real, p_mp real) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters;
begin
  c := game.ch(p_char);
  update game.characters set x = greatest(5, least(2995, p_x)), z = greatest(5, least(2995, p_z)), hp = greatest(0, p_hp), mp = greatest(0, p_mp) where id = c.id;
end $$;

create or replace function public.game_gather(p_char uuid, p_node int, p_x real, p_z real) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_craft(p_char uuid, p_recipe text, p_times int) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_equip(p_char uuid, p_item text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_unequip(p_char uuid, p_slot text) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters; old text;
begin
  c := game.ch(p_char); old := c.equipment->>p_slot; if old is null then raise exception 'Nada equipado'; end if;
  perform game.inv_add(c.id, old, 1);
  update game.characters set equipment = equipment - p_slot where id = c.id returning equipment into c.equipment;
  return c.equipment;
end $$;

create or replace function public.game_use(p_char uuid, p_item text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_kill(p_char uuid, p_mob_level int, p_boss boolean) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_die(p_char uuid, p_pvp boolean) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_class_change(p_char uuid, p_class text) returns text language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_teleport(p_char uuid, p_dest text) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters; d game.teleports; gm boolean;
begin
  c := game.ch(p_char); gm := game.gm_ok(c);
  select * into d from game.teleports where id = p_dest; if not found then raise exception 'Destino inválido'; end if;
  if not gm and not game.in_safe(c.x, c.z) then raise exception 'Use o Guardião do Portal em uma cidade'; end if;
  if not gm and c.aurum < d.cost then raise exception 'Aurum insuficiente (custa %)', d.cost; end if;
  update game.characters set aurum = aurum - case when gm then 0 else d.cost end, x = d.x, z = d.z where id = c.id;
  return jsonb_build_object('x', d.x, 'z', d.z, 'cost', case when gm then 0 else d.cost end, 'name', d.name);
end $$;

create or replace function public.game_shop_buy(p_char uuid, p_item text, p_qty int) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters; pr int;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'A loja fica nas cidades'; end if;
  select price into pr from game.shop where item_id = p_item; if not found then raise exception 'Item não vendido aqui'; end if;
  if p_qty < 1 or p_qty > 500 then raise exception 'Quantidade inválida'; end if;
  if c.aurum < pr * p_qty then raise exception 'Aurum insuficiente'; end if;
  update game.characters set aurum = aurum - pr * p_qty where id = c.id;
  perform game.inv_add(c.id, p_item, p_qty);
end $$;

create or replace function public.game_npc_sell(p_char uuid, p_item text, p_qty int) returns bigint language plpgsql security definer set search_path = game, public as $$
declare c game.characters; it game.items; pr bigint;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'Venda ao mercador nas cidades'; end if;
  select * into it from game.items where id = p_item; if not found or p_qty < 1 then raise exception 'Inválido'; end if;
  pr := round((case it.type when 'raw' then 3 when 'refined' then 9 when 'tool' then 40 when 'potion' then 6 when 'scroll' then 20 when 'special' then 400 else 120 end) * power(2.2, it.grade));
  perform game.inv_take(c.id, p_item, p_qty);
  update game.characters set aurum = aurum + pr * p_qty where id = c.id;
  return pr * p_qty;
end $$;

create or replace function public.game_market_list() returns jsonb language sql stable security definer set search_path = game, public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'seller', m.seller_name, 'mine', ch.owner = auth.uid(), 'item', m.item_id, 'qty', m.qty, 'price', m.price) order by m.item_id, m.price), '[]'::jsonb)
  from (select * from game.market order by created_at desc limit 400) m join game.characters ch on ch.id = m.seller
$$;
create or replace function public.game_market_sell(p_char uuid, p_item text, p_qty int, p_price bigint) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters;
begin
  c := game.ch(p_char);
  if not game.in_safe(c.x, c.z) then raise exception 'O mercado fica nas cidades'; end if;
  if p_qty < 1 or p_price < 1 or p_price > 1000000000 then raise exception 'Valores inválidos'; end if;
  if (select count(*) from game.market where seller = c.id) >= 20 then raise exception 'Limite de 20 ofertas'; end if;
  perform game.inv_take(c.id, p_item, p_qty);
  insert into game.market (seller, seller_name, item_id, qty, price) values (c.id, c.name, p_item, p_qty, p_price);
end $$;
create or replace function public.game_market_buy(p_char uuid, p_order bigint, p_qty int) returns void language plpgsql security definer set search_path = game, public as $$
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
end $$;
create or replace function public.game_market_cancel(p_char uuid, p_order bigint) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters; o game.market;
begin
  c := game.ch(p_char);
  select * into o from game.market where id = p_order and seller = c.id for update; if not found then raise exception 'Oferta não encontrada'; end if;
  perform game.inv_add(c.id, o.item_id, o.qty); delete from game.market where id = o.id;
end $$;

create or replace function public.game_chat(p_char uuid, p_msg text) returns void language plpgsql security definer set search_path = game, public as $$
declare c game.characters; m text := left(trim(p_msg), 200);
begin
  c := game.ch(p_char); if m = '' then return; end if;
  if c.last_chat > now() - interval '0.8 seconds' then raise exception 'Calma, uma mensagem por vez'; end if;
  update game.characters set last_chat = now() where id = c.id;
  insert into game.chat (char_id, name, is_gm, kind, msg) values (c.id, c.name, game.gm_ok(c), 'chat', m);
end $$;
create or replace function public.game_chat_recent() returns jsonb language sql stable security definer set search_path = game, public as $$
  select coalesce(jsonb_agg(row_to_json(t) order by t.id), '[]'::jsonb) from (select id, name, is_gm, kind, msg from game.chat where kind in ('chat','anuncio','sistema') order by id desc limit 30) t
$$;

create or replace function public.game_pvp(p_char uuid, p_target uuid, p_mult real) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_gm(p_char uuid, p_cmd text, p_args jsonb) returns text language plpgsql security definer set search_path = game, public as $$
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
end $$;

create table if not exists game.quests (id text primary key, min_level int not null, prereq text, goal jsonb not null, reward jsonb not null);
alter table game.quests enable row level security;
alter table game.characters add column if not exists quests jsonb not null default '{}';
create or replace function public.game_quest_done(p_char uuid, p_quest text) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters; qq game.quests; k text; v int; ups int := 0;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest; if not found then raise exception 'Missão inexistente'; end if;
  if c.quests ? p_quest then raise exception 'Missão já concluída'; end if;
  if c.level < qq.min_level then raise exception 'Requer nível %', qq.min_level; end if;
  if qq.prereq is not null and not (c.quests ? qq.prereq) then raise exception 'Conclua a missão anterior primeiro'; end if;
  if qq.goal->>'type' = 'turnin' then
    for k, v in select key, value::int from jsonb_each_text(qq.goal->'items') loop perform game.inv_take(c.id, k, v); end loop;
  end if;
  c.xp := c.xp + coalesce((qq.reward->>'xp')::bigint, 0);
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  update game.characters set xp = c.xp, level = c.level, aurum = aurum + coalesce((qq.reward->>'aurum')::bigint, 0), quests = quests || jsonb_build_object(p_quest, true) where id = c.id;
  for k, v in select key, value::int from jsonb_each_text(coalesce(qq.reward->'items', '{}')) loop perform game.inv_add(c.id, k, v); end loop;
  return jsonb_build_object('level', c.level, 'xp_now', c.xp, 'levelups', ups, 'reward', qq.reward);
end $$;

revoke execute on all functions in schema game from public, anon, authenticated;
grant execute on function game.my_char_ids() to authenticated;
grant execute on function game.on_new_user() to supabase_auth_admin;
do $$ declare f text; begin
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'game\_%' loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
;

-- ===== 20261111011102 game_seed_base =====
delete from game.shop; delete from game.teleports; delete from game.recipes; delete from game.node_state; delete from game.nodes;
delete from game.races;
insert into game.races values
('humano','l',130,40,12,5,8,8),
('humano','m',95,100,6,13,8,8),
('elfo','l',120,45,11,5,8,10),
('elfo','m',90,110,6,14,8,10),
('sombrio','l',115,42,14,5,7,9),
('sombrio','m',85,105,7,15,7,9),
('orc','l',155,38,14,4,9,8),
('orc','m',110,95,7,12,9,8),
('anao','l',145,45,13,4,10,9);
insert into game.classes values
('hum_l','Guerreiro Humano','humano','l',0,null,'guerreiro',null),
('hum_tq_1','Cavaleiro','humano','l',1,'hum_l','tanque',null),
('hum_tq_2','Paladino da Aurora','humano','l',2,'hum_tq_1','tanque',null),
('hum_tq_3','Guardião Sagrado','humano','l',3,'hum_tq_2','tanque',null),
('hum_gr_1','Combatente','humano','l',1,'hum_l','guerreiro',null),
('hum_gr_2','Mestre de Armas','humano','l',2,'hum_gr_1','guerreiro',null),
('hum_gr_3','Senhor da Guerra','humano','l',3,'hum_gr_2','guerreiro',null),
('hum_aq_1','Batedor','humano','l',1,'hum_l','arqueiro',null),
('hum_aq_2','Caçador','humano','l',2,'hum_aq_1','arqueiro',null),
('hum_aq_3','Atirador Celeste','humano','l',3,'hum_aq_2','arqueiro',null),
('hum_m','Aprendiz Arcano','humano','m',0,null,'mago',null),
('hum_mg_1','Mago','humano','m',1,'hum_m','mago',null),
('hum_mg_2','Arquimago','humano','m',2,'hum_mg_1','mago',null),
('hum_mg_3','Sábio do Fogo','humano','m',3,'hum_mg_2','mago',null),
('hum_cu_1','Clérigo','humano','m',1,'hum_m','curandeiro',null),
('hum_cu_2','Bispo','humano','m',2,'hum_cu_1','curandeiro',null),
('hum_cu_3','Santo Curador','humano','m',3,'hum_cu_2','curandeiro',null),
('elf_l','Guerreiro Élfico','elfo','l',0,null,'guerreiro',null),
('elf_tq_1','Cavaleiro Élfico','elfo','l',1,'elf_l','tanque',null),
('elf_tq_2','Templário da Floresta','elfo','l',2,'elf_tq_1','tanque',null),
('elf_tq_3','Guardião Ancestral','elfo','l',3,'elf_tq_2','tanque',null),
('elf_aq_1','Arqueiro Élfico','elfo','l',1,'elf_l','arqueiro',null),
('elf_aq_2','Patrulheiro','elfo','l',2,'elf_aq_1','arqueiro',null),
('elf_aq_3','Flecha Lunar','elfo','l',3,'elf_aq_2','arqueiro',null),
('elf_ad_1','Andarilho','elfo','l',1,'elf_l','adaga',null),
('elf_ad_2','Lâmina do Vento','elfo','l',2,'elf_ad_1','adaga',null),
('elf_ad_3','Espectro da Brisa','elfo','l',3,'elf_ad_2','adaga',null),
('elf_m','Místico Élfico','elfo','m',0,null,'mago',null),
('elf_mg_1','Feiticeiro Élfico','elfo','m',1,'elf_m','mago',null),
('elf_mg_2','Mago das Águas','elfo','m',2,'elf_mg_1','mago',null),
('elf_mg_3','Mestre das Marés','elfo','m',3,'elf_mg_2','mago',null),
('elf_cu_1','Oráculo Élfico','elfo','m',1,'elf_m','curandeiro',null),
('elf_cu_2','Ancião da Floresta','elfo','m',2,'elf_cu_1','curandeiro',null),
('elf_cu_3','Voz da Floresta','elfo','m',3,'elf_cu_2','curandeiro',null),
('de_l','Guerreiro Sombrio','sombrio','l',0,null,'guerreiro',null),
('de_tq_1','Cavaleiro Sombrio','sombrio','l',1,'de_l','tanque',null),
('de_tq_2','Vingador','sombrio','l',2,'de_tq_1','tanque',null),
('de_tq_3','Guardião da Sombra','sombrio','l',3,'de_tq_2','tanque',null),
('de_ad_1','Assassino','sombrio','l',1,'de_l','adaga',null),
('de_ad_2','Lâmina Noturna','sombrio','l',2,'de_ad_1','adaga',null),
('de_ad_3','Fantasma','sombrio','l',3,'de_ad_2','adaga',null),
('de_aq_1','Atirador Sombrio','sombrio','l',1,'de_l','arqueiro',null),
('de_aq_2','Predador','sombrio','l',2,'de_aq_1','arqueiro',null),
('de_aq_3','Caçador do Vazio','sombrio','l',3,'de_aq_2','arqueiro',null),
('de_m','Místico Sombrio','sombrio','m',0,null,'mago',null),
('de_mg_1','Feiticeiro Sombrio','sombrio','m',1,'de_m','mago',null),
('de_mg_2','Necromante','sombrio','m',2,'de_mg_1','mago',null),
('de_mg_3','Arauto do Vazio','sombrio','m',3,'de_mg_2','mago',null),
('de_xa_1','Xamã Sombrio','sombrio','m',1,'de_m','xama',null),
('de_xa_2','Profeta Sombrio','sombrio','m',2,'de_xa_1','xama',null),
('de_xa_3','Oráculo do Vazio','sombrio','m',3,'de_xa_2','xama',null),
('orc_l','Guerreiro Orc','orc','l',0,null,'guerreiro',null),
('orc_gr_1','Saqueador','orc','l',1,'orc_l','guerreiro',null),
('orc_gr_2','Destruidor','orc','l',2,'orc_gr_1','guerreiro',null),
('orc_gr_3','Titã','orc','l',3,'orc_gr_2','guerreiro',null),
('orc_mo_1','Monge','orc','l',1,'orc_l','monge',null),
('orc_mo_2','Punho de Ferro','orc','l',2,'orc_mo_1','monge',null),
('orc_mo_3','Mestre do Punho','orc','l',3,'orc_mo_2','monge',null),
('orc_m','Místico Orc','orc','m',0,null,'xama',null),
('orc_xa_1','Xamã Orc','orc','m',1,'orc_m','xama',null),
('orc_xa_2','Senhor Tribal','orc','m',2,'orc_xa_1','xama',null),
('orc_xa_3','Ancião Tribal','orc','m',3,'orc_xa_2','xama',null),
('orc_cu_1','Invocador Tribal','orc','m',1,'orc_m','curandeiro',null),
('orc_cu_2','Bramido Sagrado','orc','m',2,'orc_cu_1','curandeiro',null),
('orc_cu_3','Voz dos Ancestrais','orc','m',3,'orc_cu_2','curandeiro',null),
('dw_l','Guerreiro Anão','anao','l',0,null,'artesao',null),
('dw_co_1','Coletor','anao','l',1,'dw_l','artesao','coleta'),
('dw_co_2','Prospector','anao','l',2,'dw_co_1','artesao','coleta'),
('dw_co_3','Mestre Minerador','anao','l',3,'dw_co_2','artesao','coleta'),
('dw_fo_1','Artífice','anao','l',1,'dw_l','artesao','forja'),
('dw_fo_2','Forjador','anao','l',2,'dw_fo_1','artesao','forja'),
('dw_fo_3','Mestre Forjador','anao','l',3,'dw_fo_2','artesao','forja')
on conflict (id) do update set name=excluded.name, rank=excluded.rank, parent=excluded.parent, arch=excluded.arch, bonus=excluded.bonus;
insert into game.items values
('madeira_ng','Madeira NG',0,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_ng','Tábua NG',0,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_ng','Minério NG',0,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_ng','Barra NG',0,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_ng','Fibra NG',0,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_ng','Tecido NG',0,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_ng','Pele NG',0,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_ng','Couro NG',0,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_ng','Espada e Escudo Rústico',0,'weapon','arma','espada','{"stats":{"patk":8}}'::jsonb),
('espadao_ng','Espadão Rústico',0,'weapon','arma','espadao','{"stats":{"patk":8}}'::jsonb),
('arco_ng','Arco Rústico',0,'weapon','arma','arco','{"stats":{"patk":8}}'::jsonb),
('adaga_ng','Adagas Rústico',0,'weapon','arma','adaga','{"stats":{"patk":8}}'::jsonb),
('cajado_ng','Cajado Rústico',0,'weapon','arma','cajado','{"stats":{"matk":9}}'::jsonb),
('punhos_ng','Punhos Rústico',0,'weapon','arma','punhos','{"stats":{"patk":8}}'::jsonb),
('martelo_ng','Martelo Rústico',0,'weapon','arma','martelo','{"stats":{"patk":8}}'::jsonb),
('pesada_ng','Armadura Pesada Rústico',0,'armor','armadura','pesada','{"stats":{"pdef":10,"mdef":3,"hp":20}}'::jsonb),
('leve_ng','Armadura Leve Rústico',0,'armor','armadura','leve','{"stats":{"pdef":7,"mdef":4,"spd":0.05}}'::jsonb),
('robe_ng','Túnica Mágica Rústico',0,'armor','armadura','robe','{"stats":{"pdef":4,"mdef":8,"mp":25,"matkPct":0.1}}'::jsonb),
('kit_ng','Kit de Coleta NG',0,'tool',null,null,'{"stats":{}}'::jsonb),
('madeira_d','Madeira D',1,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_d','Tábua D',1,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_d','Minério D',1,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_d','Barra D',1,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_d','Fibra D',1,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_d','Tecido D',1,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_d','Pele D',1,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_d','Couro D',1,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_d','Espada e Escudo de Bronze',1,'weapon','arma','espada','{"stats":{"patk":17.6}}'::jsonb),
('espadao_d','Espadão de Bronze',1,'weapon','arma','espadao','{"stats":{"patk":17.6}}'::jsonb),
('arco_d','Arco de Bronze',1,'weapon','arma','arco','{"stats":{"patk":17.6}}'::jsonb),
('adaga_d','Adagas de Bronze',1,'weapon','arma','adaga','{"stats":{"patk":17.6}}'::jsonb),
('cajado_d','Cajado de Bronze',1,'weapon','arma','cajado','{"stats":{"matk":19.8}}'::jsonb),
('punhos_d','Punhos de Bronze',1,'weapon','arma','punhos','{"stats":{"patk":17.6}}'::jsonb),
('martelo_d','Martelo de Bronze',1,'weapon','arma','martelo','{"stats":{"patk":17.6}}'::jsonb),
('pesada_d','Armadura Pesada de Bronze',1,'armor','armadura','pesada','{"stats":{"pdef":22,"mdef":6.6000000000000005,"hp":44}}'::jsonb),
('leve_d','Armadura Leve de Bronze',1,'armor','armadura','leve','{"stats":{"pdef":15.400000000000002,"mdef":8.8,"spd":0.05}}'::jsonb),
('robe_d','Túnica Mágica de Bronze',1,'armor','armadura','robe','{"stats":{"pdef":8.8,"mdef":17.6,"mp":55.00000000000001,"matkPct":0.1}}'::jsonb),
('kit_d','Kit de Coleta D',1,'tool',null,null,'{"stats":{}}'::jsonb),
('madeira_c','Madeira C',2,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_c','Tábua C',2,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_c','Minério C',2,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_c','Barra C',2,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_c','Fibra C',2,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_c','Tecido C',2,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_c','Pele C',2,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_c','Couro C',2,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_c','Espada e Escudo de Aço',2,'weapon','arma','espada','{"stats":{"patk":28.8}}'::jsonb),
('espadao_c','Espadão de Aço',2,'weapon','arma','espadao','{"stats":{"patk":28.8}}'::jsonb),
('arco_c','Arco de Aço',2,'weapon','arma','arco','{"stats":{"patk":28.8}}'::jsonb),
('adaga_c','Adagas de Aço',2,'weapon','arma','adaga','{"stats":{"patk":28.8}}'::jsonb),
('cajado_c','Cajado de Aço',2,'weapon','arma','cajado','{"stats":{"matk":32.4}}'::jsonb),
('punhos_c','Punhos de Aço',2,'weapon','arma','punhos','{"stats":{"patk":28.8}}'::jsonb),
('martelo_c','Martelo de Aço',2,'weapon','arma','martelo','{"stats":{"patk":28.8}}'::jsonb),
('pesada_c','Armadura Pesada de Aço',2,'armor','armadura','pesada','{"stats":{"pdef":36,"mdef":10.8,"hp":72}}'::jsonb),
('leve_c','Armadura Leve de Aço',2,'armor','armadura','leve','{"stats":{"pdef":25.2,"mdef":14.4,"spd":0.05}}'::jsonb),
('robe_c','Túnica Mágica de Aço',2,'armor','armadura','robe','{"stats":{"pdef":14.4,"mdef":28.8,"mp":90,"matkPct":0.1}}'::jsonb),
('kit_c','Kit de Coleta C',2,'tool',null,null,'{"stats":{}}'::jsonb),
('madeira_b','Madeira B',3,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_b','Tábua B',3,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_b','Minério B',3,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_b','Barra B',3,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_b','Fibra B',3,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_b','Tecido B',3,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_b','Pele B',3,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_b','Couro B',3,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_b','Espada e Escudo Azurita',3,'weapon','arma','espada','{"stats":{"patk":40}}'::jsonb),
('espadao_b','Espadão Azurita',3,'weapon','arma','espadao','{"stats":{"patk":40}}'::jsonb),
('arco_b','Arco Azurita',3,'weapon','arma','arco','{"stats":{"patk":40}}'::jsonb),
('adaga_b','Adagas Azurita',3,'weapon','arma','adaga','{"stats":{"patk":40}}'::jsonb),
('cajado_b','Cajado Azurita',3,'weapon','arma','cajado','{"stats":{"matk":45}}'::jsonb),
('punhos_b','Punhos Azurita',3,'weapon','arma','punhos','{"stats":{"patk":40}}'::jsonb),
('martelo_b','Martelo Azurita',3,'weapon','arma','martelo','{"stats":{"patk":40}}'::jsonb),
('pesada_b','Armadura Pesada Azurita',3,'armor','armadura','pesada','{"stats":{"pdef":50,"mdef":15,"hp":100}}'::jsonb),
('leve_b','Armadura Leve Azurita',3,'armor','armadura','leve','{"stats":{"pdef":35,"mdef":20,"spd":0.05}}'::jsonb),
('robe_b','Túnica Mágica Azurita',3,'armor','armadura','robe','{"stats":{"pdef":20,"mdef":40,"mp":125,"matkPct":0.1}}'::jsonb),
('kit_b','Kit de Coleta B',3,'tool',null,null,'{"stats":{}}'::jsonb),
('madeira_a','Madeira A',4,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_a','Tábua A',4,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_a','Minério A',4,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_a','Barra A',4,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_a','Fibra A',4,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_a','Tecido A',4,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_a','Pele A',4,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_a','Couro A',4,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_a','Espada e Escudo Rubro',4,'weapon','arma','espada','{"stats":{"patk":52.8}}'::jsonb),
('espadao_a','Espadão Rubro',4,'weapon','arma','espadao','{"stats":{"patk":52.8}}'::jsonb),
('arco_a','Arco Rubro',4,'weapon','arma','arco','{"stats":{"patk":52.8}}'::jsonb),
('adaga_a','Adagas Rubro',4,'weapon','arma','adaga','{"stats":{"patk":52.8}}'::jsonb),
('cajado_a','Cajado Rubro',4,'weapon','arma','cajado','{"stats":{"matk":59.4}}'::jsonb),
('punhos_a','Punhos Rubro',4,'weapon','arma','punhos','{"stats":{"patk":52.8}}'::jsonb),
('martelo_a','Martelo Rubro',4,'weapon','arma','martelo','{"stats":{"patk":52.8}}'::jsonb),
('pesada_a','Armadura Pesada Rubro',4,'armor','armadura','pesada','{"stats":{"pdef":66,"mdef":19.799999999999997,"hp":132}}'::jsonb),
('leve_a','Armadura Leve Rubro',4,'armor','armadura','leve','{"stats":{"pdef":46.199999999999996,"mdef":26.4,"spd":0.05}}'::jsonb),
('robe_a','Túnica Mágica Rubro',4,'armor','armadura','robe','{"stats":{"pdef":26.4,"mdef":52.8,"mp":165,"matkPct":0.1}}'::jsonb),
('kit_a','Kit de Coleta A',4,'tool',null,null,'{"stats":{}}'::jsonb),
('madeira_s','Madeira S',5,'raw',null,null,'{"stats":{}}'::jsonb),
('tabua_s','Tábua S',5,'refined',null,null,'{"stats":{}}'::jsonb),
('minerio_s','Minério S',5,'raw',null,null,'{"stats":{}}'::jsonb),
('barra_s','Barra S',5,'refined',null,null,'{"stats":{}}'::jsonb),
('fibra_s','Fibra S',5,'raw',null,null,'{"stats":{}}'::jsonb),
('tecido_s','Tecido S',5,'refined',null,null,'{"stats":{}}'::jsonb),
('pele_s','Pele S',5,'raw',null,null,'{"stats":{}}'::jsonb),
('couro_s','Couro S',5,'refined',null,null,'{"stats":{}}'::jsonb),
('espada_s','Espada e Escudo Celestial',5,'weapon','arma','espada','{"stats":{"patk":70.4}}'::jsonb),
('espadao_s','Espadão Celestial',5,'weapon','arma','espadao','{"stats":{"patk":70.4}}'::jsonb),
('arco_s','Arco Celestial',5,'weapon','arma','arco','{"stats":{"patk":70.4}}'::jsonb),
('adaga_s','Adagas Celestial',5,'weapon','arma','adaga','{"stats":{"patk":70.4}}'::jsonb),
('cajado_s','Cajado Celestial',5,'weapon','arma','cajado','{"stats":{"matk":79.2}}'::jsonb),
('punhos_s','Punhos Celestial',5,'weapon','arma','punhos','{"stats":{"patk":70.4}}'::jsonb),
('martelo_s','Martelo Celestial',5,'weapon','arma','martelo','{"stats":{"patk":70.4}}'::jsonb),
('pesada_s','Armadura Pesada Celestial',5,'armor','armadura','pesada','{"stats":{"pdef":88,"mdef":26.400000000000002,"hp":176}}'::jsonb),
('leve_s','Armadura Leve Celestial',5,'armor','armadura','leve','{"stats":{"pdef":61.60000000000001,"mdef":35.2,"spd":0.05}}'::jsonb),
('robe_s','Túnica Mágica Celestial',5,'armor','armadura','robe','{"stats":{"pdef":35.2,"mdef":70.4,"mp":220.00000000000003,"matkPct":0.1}}'::jsonb),
('kit_s','Kit de Coleta S',5,'tool',null,null,'{"stats":{}}'::jsonb),
('gema','Gema Arcana',3,'special',null,null,'{"stats":{}}'::jsonb),
('fragmento','Fragmento Estelar',5,'special',null,null,'{"stats":{}}'::jsonb),
('pocao_hp','Poção de Vida',0,'potion',null,null,'{"stats":{"hpPct":0.3}}'::jsonb),
('pocao_hp2','Poção de Vida Maior',2,'potion',null,null,'{"stats":{"hpPct":0.6}}'::jsonb),
('pocao_mp','Poção de Mana',1,'potion',null,null,'{"stats":{"mpPct":0.4}}'::jsonb),
('retorno','Pergaminho de Retorno',0,'scroll',null,null,'{"stats":{}}'::jsonb)
on conflict (id) do update set name=excluded.name, grade=excluded.grade, type=excluded.type, slot=excluded.slot, kind=excluded.kind, data=excluded.data;
insert into game.recipes values
('tabua_ng','tabua_ng',1,'refinaria','refino',0,'{"madeira_ng":2}'::jsonb,6),
('barra_ng','barra_ng',1,'refinaria','refino',0,'{"minerio_ng":2}'::jsonb,6),
('tecido_ng','tecido_ng',1,'refinaria','refino',0,'{"fibra_ng":2}'::jsonb,6),
('couro_ng','couro_ng',1,'refinaria','refino',0,'{"pele_ng":2}'::jsonb,6),
('espada_ng','espada_ng',1,'forja','forja',0,'{"barra_ng":6,"couro_ng":2}'::jsonb,22),
('espadao_ng','espadao_ng',1,'forja','forja',0,'{"barra_ng":9,"couro_ng":2}'::jsonb,22),
('arco_ng','arco_ng',1,'forja','forja',0,'{"tabua_ng":7,"tecido_ng":2}'::jsonb,22),
('adaga_ng','adaga_ng',1,'forja','forja',0,'{"barra_ng":4,"couro_ng":2}'::jsonb,22),
('cajado_ng','cajado_ng',1,'forja','forja',0,'{"tabua_ng":5,"tecido_ng":3,"barra_ng":1}'::jsonb,22),
('punhos_ng','punhos_ng',1,'forja','forja',0,'{"barra_ng":4,"couro_ng":3}'::jsonb,22),
('martelo_ng','martelo_ng',1,'forja','forja',0,'{"barra_ng":7,"tabua_ng":2}'::jsonb,22),
('pesada_ng','pesada_ng',1,'forja','forja',0,'{"barra_ng":10,"couro_ng":2}'::jsonb,22),
('leve_ng','leve_ng',1,'forja','forja',0,'{"couro_ng":9,"tecido_ng":2}'::jsonb,22),
('robe_ng','robe_ng',1,'forja','forja',0,'{"tecido_ng":10,"couro_ng":1}'::jsonb,22),
('kit_ng','kit_ng',1,'forja','forja',0,'{"tabua_ng":3,"barra_ng":3}'::jsonb,15),
('tabua_d','tabua_d',1,'refinaria','refino',1,'{"madeira_d":2,"tabua_ng":1}'::jsonb,12),
('barra_d','barra_d',1,'refinaria','refino',1,'{"minerio_d":2,"barra_ng":1}'::jsonb,12),
('tecido_d','tecido_d',1,'refinaria','refino',1,'{"fibra_d":2,"tecido_ng":1}'::jsonb,12),
('couro_d','couro_d',1,'refinaria','refino',1,'{"pele_d":2,"couro_ng":1}'::jsonb,12),
('espada_d','espada_d',1,'forja','forja',1,'{"barra_d":6,"couro_d":2}'::jsonb,44),
('espadao_d','espadao_d',1,'forja','forja',1,'{"barra_d":9,"couro_d":2}'::jsonb,44),
('arco_d','arco_d',1,'forja','forja',1,'{"tabua_d":7,"tecido_d":2}'::jsonb,44),
('adaga_d','adaga_d',1,'forja','forja',1,'{"barra_d":4,"couro_d":2}'::jsonb,44),
('cajado_d','cajado_d',1,'forja','forja',1,'{"tabua_d":5,"tecido_d":3,"barra_d":1}'::jsonb,44),
('punhos_d','punhos_d',1,'forja','forja',1,'{"barra_d":4,"couro_d":3}'::jsonb,44),
('martelo_d','martelo_d',1,'forja','forja',1,'{"barra_d":7,"tabua_d":2}'::jsonb,44),
('pesada_d','pesada_d',1,'forja','forja',1,'{"barra_d":10,"couro_d":2}'::jsonb,44),
('leve_d','leve_d',1,'forja','forja',1,'{"couro_d":9,"tecido_d":2}'::jsonb,44),
('robe_d','robe_d',1,'forja','forja',1,'{"tecido_d":10,"couro_d":1}'::jsonb,44),
('kit_d','kit_d',1,'forja','forja',1,'{"tabua_d":3,"barra_d":3}'::jsonb,30),
('tabua_c','tabua_c',1,'refinaria','refino',2,'{"madeira_c":2,"tabua_d":1}'::jsonb,18),
('barra_c','barra_c',1,'refinaria','refino',2,'{"minerio_c":2,"barra_d":1}'::jsonb,18),
('tecido_c','tecido_c',1,'refinaria','refino',2,'{"fibra_c":2,"tecido_d":1}'::jsonb,18),
('couro_c','couro_c',1,'refinaria','refino',2,'{"pele_c":2,"couro_d":1}'::jsonb,18),
('espada_c','espada_c',1,'forja','forja',2,'{"barra_c":6,"couro_c":2}'::jsonb,66),
('espadao_c','espadao_c',1,'forja','forja',2,'{"barra_c":9,"couro_c":2}'::jsonb,66),
('arco_c','arco_c',1,'forja','forja',2,'{"tabua_c":7,"tecido_c":2}'::jsonb,66),
('adaga_c','adaga_c',1,'forja','forja',2,'{"barra_c":4,"couro_c":2}'::jsonb,66),
('cajado_c','cajado_c',1,'forja','forja',2,'{"tabua_c":5,"tecido_c":3,"barra_c":1}'::jsonb,66),
('punhos_c','punhos_c',1,'forja','forja',2,'{"barra_c":4,"couro_c":3}'::jsonb,66),
('martelo_c','martelo_c',1,'forja','forja',2,'{"barra_c":7,"tabua_c":2}'::jsonb,66),
('pesada_c','pesada_c',1,'forja','forja',2,'{"barra_c":10,"couro_c":2}'::jsonb,66),
('leve_c','leve_c',1,'forja','forja',2,'{"couro_c":9,"tecido_c":2}'::jsonb,66),
('robe_c','robe_c',1,'forja','forja',2,'{"tecido_c":10,"couro_c":1}'::jsonb,66),
('kit_c','kit_c',1,'forja','forja',2,'{"tabua_c":3,"barra_c":3}'::jsonb,45),
('tabua_b','tabua_b',1,'refinaria','refino',3,'{"madeira_b":3,"tabua_c":1}'::jsonb,24),
('barra_b','barra_b',1,'refinaria','refino',3,'{"minerio_b":3,"barra_c":1}'::jsonb,24),
('tecido_b','tecido_b',1,'refinaria','refino',3,'{"fibra_b":3,"tecido_c":1}'::jsonb,24),
('couro_b','couro_b',1,'refinaria','refino',3,'{"pele_b":3,"couro_c":1}'::jsonb,24),
('espada_b','espada_b',1,'forja','forja',3,'{"barra_b":6,"couro_b":2,"gema":1}'::jsonb,88),
('espadao_b','espadao_b',1,'forja','forja',3,'{"barra_b":9,"couro_b":2,"gema":1}'::jsonb,88),
('arco_b','arco_b',1,'forja','forja',3,'{"tabua_b":7,"tecido_b":2,"gema":1}'::jsonb,88),
('adaga_b','adaga_b',1,'forja','forja',3,'{"barra_b":4,"couro_b":2,"gema":1}'::jsonb,88),
('cajado_b','cajado_b',1,'forja','forja',3,'{"tabua_b":5,"tecido_b":3,"barra_b":1,"gema":1}'::jsonb,88),
('punhos_b','punhos_b',1,'forja','forja',3,'{"barra_b":4,"couro_b":3,"gema":1}'::jsonb,88),
('martelo_b','martelo_b',1,'forja','forja',3,'{"barra_b":7,"tabua_b":2,"gema":1}'::jsonb,88),
('pesada_b','pesada_b',1,'forja','forja',3,'{"barra_b":10,"couro_b":2,"gema":1}'::jsonb,88),
('leve_b','leve_b',1,'forja','forja',3,'{"couro_b":9,"tecido_b":2,"gema":1}'::jsonb,88),
('robe_b','robe_b',1,'forja','forja',3,'{"tecido_b":10,"couro_b":1,"gema":1}'::jsonb,88),
('kit_b','kit_b',1,'forja','forja',3,'{"tabua_b":3,"barra_b":3}'::jsonb,60),
('tabua_a','tabua_a',1,'refinaria','refino',4,'{"madeira_a":3,"tabua_b":1}'::jsonb,30),
('barra_a','barra_a',1,'refinaria','refino',4,'{"minerio_a":3,"barra_b":1}'::jsonb,30),
('tecido_a','tecido_a',1,'refinaria','refino',4,'{"fibra_a":3,"tecido_b":1}'::jsonb,30),
('couro_a','couro_a',1,'refinaria','refino',4,'{"pele_a":3,"couro_b":1}'::jsonb,30),
('espada_a','espada_a',1,'forja','forja',4,'{"barra_a":6,"couro_a":2,"gema":1}'::jsonb,110),
('espadao_a','espadao_a',1,'forja','forja',4,'{"barra_a":9,"couro_a":2,"gema":1}'::jsonb,110),
('arco_a','arco_a',1,'forja','forja',4,'{"tabua_a":7,"tecido_a":2,"gema":1}'::jsonb,110),
('adaga_a','adaga_a',1,'forja','forja',4,'{"barra_a":4,"couro_a":2,"gema":1}'::jsonb,110),
('cajado_a','cajado_a',1,'forja','forja',4,'{"tabua_a":5,"tecido_a":3,"barra_a":1,"gema":1}'::jsonb,110),
('punhos_a','punhos_a',1,'forja','forja',4,'{"barra_a":4,"couro_a":3,"gema":1}'::jsonb,110),
('martelo_a','martelo_a',1,'forja','forja',4,'{"barra_a":7,"tabua_a":2,"gema":1}'::jsonb,110),
('pesada_a','pesada_a',1,'forja','forja',4,'{"barra_a":10,"couro_a":2,"gema":1}'::jsonb,110),
('leve_a','leve_a',1,'forja','forja',4,'{"couro_a":9,"tecido_a":2,"gema":1}'::jsonb,110),
('robe_a','robe_a',1,'forja','forja',4,'{"tecido_a":10,"couro_a":1,"gema":1}'::jsonb,110),
('kit_a','kit_a',1,'forja','forja',4,'{"tabua_a":3,"barra_a":3}'::jsonb,75),
('tabua_s','tabua_s',1,'refinaria','refino',5,'{"madeira_s":3,"tabua_a":1}'::jsonb,36),
('barra_s','barra_s',1,'refinaria','refino',5,'{"minerio_s":3,"barra_a":1}'::jsonb,36),
('tecido_s','tecido_s',1,'refinaria','refino',5,'{"fibra_s":3,"tecido_a":1}'::jsonb,36),
('couro_s','couro_s',1,'refinaria','refino',5,'{"pele_s":3,"couro_a":1}'::jsonb,36),
('espada_s','espada_s',1,'forja','forja',5,'{"barra_s":6,"couro_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('espadao_s','espadao_s',1,'forja','forja',5,'{"barra_s":9,"couro_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('arco_s','arco_s',1,'forja','forja',5,'{"tabua_s":7,"tecido_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('adaga_s','adaga_s',1,'forja','forja',5,'{"barra_s":4,"couro_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('cajado_s','cajado_s',1,'forja','forja',5,'{"tabua_s":5,"tecido_s":3,"barra_s":1,"gema":2,"fragmento":2}'::jsonb,132),
('punhos_s','punhos_s',1,'forja','forja',5,'{"barra_s":4,"couro_s":3,"gema":2,"fragmento":2}'::jsonb,132),
('martelo_s','martelo_s',1,'forja','forja',5,'{"barra_s":7,"tabua_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('pesada_s','pesada_s',1,'forja','forja',5,'{"barra_s":10,"couro_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('leve_s','leve_s',1,'forja','forja',5,'{"couro_s":9,"tecido_s":2,"gema":2,"fragmento":2}'::jsonb,132),
('robe_s','robe_s',1,'forja','forja',5,'{"tecido_s":10,"couro_s":1,"gema":2,"fragmento":2}'::jsonb,132),
('kit_s','kit_s',1,'forja','forja',5,'{"tabua_s":3,"barra_s":3}'::jsonb,90),
('pocao_hp','pocao_hp',2,'alquimia','refino',0,'{"fibra_ng":3}'::jsonb,8),
('pocao_mp','pocao_mp',2,'alquimia','refino',1,'{"fibra_d":2,"pele_ng":1}'::jsonb,14),
('pocao_hp2','pocao_hp2',2,'alquimia','refino',2,'{"fibra_c":3,"tecido_d":1}'::jsonb,24),
('retorno','retorno',2,'alquimia','refino',0,'{"tecido_ng":1,"madeira_ng":1}'::jsonb,6);
insert into game.towns values
(0,'aurora','Vila Aurora',1500,2550,1,19),
(1,'dourado','Forte Dourado',650,2050,20,39),
(2,'pedra','Pedra Alta',2350,1950,40,51),
(3,'sylvar','Sylvar',1500,1450,52,60),
(4,'rubra','Cidadela Rubra',650,800,61,75),
(5,'celeste','Bastião Celeste',2350,650,76,80)
on conflict (idx) do update set name=excluded.name, x=excluded.x, z=excluded.z;
insert into game.teleports values
('town:aurora','Vila Aurora',1500,2575,1,85),
('spot:aurora:0','Campos do Amanhecer',1246,2458,10,400),
('spot:aurora:1','Bosque dos Javalis',1734,2415,10,400),
('town:dourado','Forte Dourado',650,2075,20,750),
('spot:dourado:0','Planície dos Bandidos',515,2284,30,1100),
('spot:dourado:1','Ninho das Aranhas',558,1796,30,1100),
('town:pedra','Pedra Alta',2350,1975,40,1450),
('spot:pedra:0','Pedreira dos Golens',2485,2184,46,1660),
('spot:pedra:1','Cripta Esquecida',2485,1716,46,1660),
('town:sylvar','Sylvar',1500,1475,52,1870),
('spot:sylvar:0','Coração da Mata',1754,1542,56,2010),
('spot:sylvar:1','Vale Espectral',1246,1542,56,2010),
('town:rubra','Cidadela Rubra',650,825,61,2185),
('spot:rubra:0','Deserto Escarlate',500,917,68,2430),
('spot:rubra:1','Fenda Demoníaca',697,534,68,2430),
('town:celeste','Bastião Celeste',2350,675,76,2710),
('spot:celeste:0','Ninho dos Dragões',2303,916,78,2780),
('spot:celeste:1','Ruínas de Aeternum',2176,443,78,2780);
delete from game.quests;
insert into game.quests values
('m01',1,null,'{"type":"kill","fam":"javali","n":5}'::jsonb,'{"xp":120,"aurum":150,"items":{"pocao_hp":5}}'::jsonb),
('m02',5,'m01','{"type":"kill","fam":"lobo","n":8}'::jsonb,'{"xp":2500,"aurum":400,"items":{"kit_ng":1}}'::jsonb),
('m03',12,'m02','{"type":"boss","fam":"rei_javali","spot":["aurora",1]}'::jsonb,'{"xp":30000,"aurum":2500,"items":{"retorno":3,"pocao_hp":10}}'::jsonb),
('m04',18,'m03','{"type":"reach","town":"dourado"}'::jsonb,'{"xp":20000,"aurum":1500}'::jsonb),
('m05',22,'m04','{"type":"kill","fam":"bandido","n":12}'::jsonb,'{"xp":90000,"aurum":3000,"items":{"pocao_mp":10}}'::jsonb),
('m06',32,'m05','{"type":"boss","fam":"rainha","spot":["dourado",1]}'::jsonb,'{"xp":400000,"aurum":9000,"items":{"kit_d":1}}'::jsonb),
('m07',40,'m06','{"type":"kill","fam":"golem","n":10}'::jsonb,'{"xp":600000,"aurum":9000}'::jsonb),
('m08',48,'m07','{"type":"boss","fam":"golem_anc","spot":["pedra",0]}'::jsonb,'{"xp":2000000,"aurum":20000,"items":{"gema":2}}'::jsonb),
('m09',52,'m08','{"type":"kill","fam":"lobo_esp","n":12}'::jsonb,'{"xp":1500000,"aurum":20000}'::jsonb),
('m10',58,'m09','{"type":"boss","fam":"ent_mil","spot":["sylvar",0]}'::jsonb,'{"xp":5000000,"aurum":40000,"items":{"gema":3}}'::jsonb),
('m11',61,'m10','{"type":"kill","fam":"demonio","n":15}'::jsonb,'{"xp":4000000,"aurum":40000}'::jsonb),
('m12',72,'m11','{"type":"boss","fam":"senhor_dem","spot":["rubra",1]}'::jsonb,'{"xp":12000000,"aurum":90000,"items":{"gema":4,"fragmento":1}}'::jsonb),
('m13',76,'m12','{"type":"kill","fam":"caido","n":15}'::jsonb,'{"xp":10000000,"aurum":90000,"items":{"fragmento":1}}'::jsonb),
('m14',80,'m13','{"type":"boss","fam":"dragao","spot":["celeste",1]}'::jsonb,'{"xp":30000000,"aurum":500000,"items":{"fragmento":4,"gema":6}}'::jsonb),
('s_aur1',1,null,'{"type":"turnin","items":{"madeira_ng":10}}'::jsonb,'{"xp":400,"aurum":250,"items":{"pocao_hp":5}}'::jsonb),
('s_aur2',4,null,'{"type":"turnin","items":{"barra_ng":5}}'::jsonb,'{"xp":1500,"aurum":400,"items":{"kit_ng":1}}'::jsonb),
('s_dou1',20,null,'{"type":"turnin","items":{"couro_d":8}}'::jsonb,'{"xp":60000,"aurum":2500}'::jsonb),
('s_dou2',26,null,'{"type":"kill","fam":"aranha","n":15}'::jsonb,'{"xp":120000,"aurum":3500,"items":{"pocao_mp":8}}'::jsonb),
('s_ped1',40,null,'{"type":"turnin","items":{"barra_c":10}}'::jsonb,'{"xp":500000,"aurum":9000}'::jsonb),
('s_ped2',44,null,'{"type":"kill","fam":"esqueleto","n":15}'::jsonb,'{"xp":700000,"aurum":10000,"items":{"pocao_hp2":10}}'::jsonb),
('s_syl1',52,null,'{"type":"turnin","items":{"tecido_b":10}}'::jsonb,'{"xp":1500000,"aurum":25000,"items":{"gema":1}}'::jsonb),
('s_syl2',55,null,'{"type":"kill","fam":"ent","n":10}'::jsonb,'{"xp":1800000,"aurum":25000}'::jsonb),
('s_rub1',61,null,'{"type":"turnin","items":{"couro_a":10}}'::jsonb,'{"xp":3000000,"aurum":50000,"items":{"gema":2}}'::jsonb),
('s_rub2',66,null,'{"type":"kill","fam":"lagarto","n":15}'::jsonb,'{"xp":3500000,"aurum":50000}'::jsonb),
('s_cel1',76,null,'{"type":"turnin","items":{"barra_s":5,"fragmento":1}}'::jsonb,'{"xp":8000000,"aurum":150000,"items":{"gema":3}}'::jsonb),
('s_cel2',78,null,'{"type":"kill","fam":"dragonete","n":20}'::jsonb,'{"xp":9000000,"aurum":150000,"items":{"fragmento":1}}'::jsonb);
insert into game.shop values
('pocao_hp',25),('pocao_mp',60),('retorno',80),('kit_ng',150),('espada_ng',300),('espadao_ng',300),('arco_ng',300),('adaga_ng',300),('cajado_ng',300),('punhos_ng',300),('martelo_ng',300),('pesada_ng',350),('leve_ng',350),('robe_ng',350);
;

-- ===== 20261111020801 valtheria_look =====
alter table game.characters add column if not exists look jsonb not null default '{}';

create or replace function public.game_create_char2(p_name text, p_race text, p_type text, p_gender text, p_look jsonb) returns uuid language plpgsql security definer set search_path = game, public as $$
declare a game.accounts; cl game.classes; nm text := trim(p_name); nid uuid; w text; ar text; lk jsonb;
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
          cl.id, jsonb_build_object('arma', w, 'armadura', ar), 1500 + (random() * 10 - 5), 2578 + (random() * 6 - 3))
  returning id into nid;
  perform game.inv_add(nid, 'pocao_hp', 8); perform game.inv_add(nid, 'retorno', 2);
  return nid;
end $$;

create or replace function public.game_chars() returns jsonb language plpgsql security definer set search_path = game, public as $$
declare a game.accounts;
begin
  a := game.acct();
  return jsonb_build_object('is_gm', a.is_gm, 'username', a.username, 'chars', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'race', race, 'type', type, 'gender', gender,
    'hair', hair, 'hair_color', hair_color, 'skin', skin, 'look', look, 'class_id', class_id, 'level', level, 'equipment', equipment) order by created_at) from game.characters where owner = a.id), '[]'::jsonb));
end $$;

revoke execute on function public.game_create_char2(text, text, text, text, jsonb) from public, anon;
grant execute on function public.game_create_char2(text, text, text, text, jsonb) to authenticated;
;

-- ===== 20261111025754 valtheria_v3_rates_bossdrops =====
create table if not exists game.boss_drops (
  fam text not null,
  item text not null references game.items(id),
  qty int not null default 1,
  chance real not null default 1,
  primary key (fam, item)
);
alter table game.boss_drops enable row level security;

create or replace function game.power(c game.characters) returns jsonb language plpgsql stable security definer set search_path = game, public as $$
declare r game.races; cl game.classes; w game.items; f real; rm real; magic boolean; patk real; matk real; pdef real; mdef real; hp real;
  s_patk real := 0; s_matk real := 0; s_pdef real := 0; s_mdef real := 0; s_hp real := 0; s_mpct real := 0; k text; v text; it game.items;
begin
  select * into r from game.races where race = c.race and type = c.type;
  select * into cl from game.classes where id = c.class_id;
  select * into w from game.items where id = c.equipment->>'arma';
  for k, v in select key, value from jsonb_each_text(coalesce(c.equipment, '{}'::jsonb)) loop
    if k = 'arma' then continue; end if;
    select * into it from game.items where id = v; if not found then continue; end if;
    s_patk := s_patk + coalesce((it.data->'stats'->>'patk')::real, 0);
    s_matk := s_matk + coalesce((it.data->'stats'->>'matk')::real, 0);
    s_pdef := s_pdef + coalesce((it.data->'stats'->>'pdef')::real, 0);
    s_mdef := s_mdef + coalesce((it.data->'stats'->>'mdef')::real, 0);
    s_hp := s_hp + coalesce((it.data->'stats'->>'hp')::real, 0);
    s_mpct := s_mpct + coalesce((it.data->'stats'->>'matkPct')::real, 0);
  end loop;
  f := power(1.05, c.level - 1); rm := (array[1, 1.1, 1.25, 1.45])[cl.rank + 1];
  magic := coalesce(w.kind = 'cajado', c.type = 'm');
  patk := (r.patk + coalesce((w.data->'stats'->>'patk')::real, 0) + s_patk) * f * rm;
  matk := (r.matk + coalesce((w.data->'stats'->>'matk')::real, 0) + s_matk) * f * rm * (1 + s_mpct);
  pdef := (r.pdef + s_pdef) * f;
  mdef := (r.mdef + s_mdef) * f;
  hp := r.hp * f * (1 + 0.03 * cl.rank) + s_hp;
  return jsonb_build_object('magic', magic, 'atk', case when magic then matk else patk end, 'pdef', pdef, 'mdef', mdef, 'hp', hp);
end $$;

create or replace function public.game_kill2(p_char uuid, p_mob_level int, p_boss boolean, p_fam text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
  if special then
    for bd in select * from game.boss_drops where fam = p_fam loop
      if random() < bd.chance then perform game.inv_add(c.id, bd.item, bd.qty); drops := drops || jsonb_build_object(bd.item, bd.qty); if bd.chance < 1 then uniq := bd.item; end if; end if;
    end loop;
  end if;
  if p_boss then insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' derrotou um Chefe de nível ' || ml || '!' ||
     case when uniq is not null then ' Obteve o item único ' || (select name from game.items where id = uniq) || '!' else '' end); end if;
  return jsonb_build_object('xp', gain, 'level', c.level, 'xp_now', c.xp, 'aurum', au, 'drops', drops, 'levelups', ups, 'unique', uniq);
end $$;
revoke execute on function public.game_kill2(uuid, int, boolean, text) from public, anon;
grant execute on function public.game_kill2(uuid, int, boolean, text) to authenticated;

create or replace function public.game_quest_done(p_char uuid, p_quest text) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters; qq game.quests; k text; v int; ups int := 0;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest; if not found then raise exception 'Missão inexistente'; end if;
  if c.quests ? p_quest then raise exception 'Missão já concluída'; end if;
  if c.level < qq.min_level then raise exception 'Requer nível %', qq.min_level; end if;
  if qq.prereq is not null and not (c.quests ? qq.prereq) then raise exception 'Conclua a missão anterior primeiro'; end if;
  if qq.goal->>'type' = 'turnin' then
    for k, v in select key, value::int from jsonb_each_text(qq.goal->'items') loop perform game.inv_take(c.id, k, v); end loop;
  end if;
  c.xp := c.xp + coalesce((qq.reward->>'xp')::bigint, 0) * 50;
  while c.level < 80 and c.xp >= game.need(c.level) loop c.xp := c.xp - game.need(c.level); c.level := c.level + 1; ups := ups + 1; end loop;
  if c.level >= 80 then c.xp := least(c.xp, game.need(80)); end if;
  update game.characters set xp = c.xp, level = c.level, aurum = aurum + coalesce((qq.reward->>'aurum')::bigint, 0) * 50, quests = quests || jsonb_build_object(p_quest, true) where id = c.id;
  for k, v in select key, value::int from jsonb_each_text(coalesce(qq.reward->'items', '{}')) loop perform game.inv_add(c.id, k, v); end loop;
  return jsonb_build_object('level', c.level, 'xp_now', c.xp, 'levelups', ups, 'reward', qq.reward);
end $$;

create or replace function public.game_create_char2(p_name text, p_race text, p_type text, p_gender text, p_look jsonb) returns uuid language plpgsql security definer set search_path = game, public as $$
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
end $$;
;

-- ===== 20261111035052 valtheria_v4_enchant_daily =====
alter table game.characters add column if not exists enchant jsonb not null default '{}';
create or replace function game.power(c game.characters) returns jsonb language plpgsql stable security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_kill2(p_char uuid, p_mob_level int, p_boss boolean, p_fam text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_quest_done(p_char uuid, p_quest text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;

create or replace function public.game_enchant(p_char uuid, p_slot text) returns jsonb language plpgsql security definer set search_path = game, public as $$
declare c game.characters; it game.items; sc text; n int; ok boolean; ch real;
begin
  c := game.ch(p_char);
  select * into it from game.items where id = c.equipment->>p_slot; if not found then raise exception 'Nada equipado nesse espaço'; end if;
  sc := (case when p_slot = 'arma' then 'enc_arma_' else 'enc_arm_' end) || lower((array['NG','D','C','B','A','S'])[it.grade + 1]);
  n := coalesce((c.enchant->>it.id)::int, 0);
  if n >= 10 then raise exception 'Já está no máximo (+10)'; end if;
  perform game.inv_take(c.id, sc, 1);
  ch := case when n < 3 then 1 else greatest(0.3, 0.66 - (n - 3) * 0.04) end;
  ok := random() < ch;
  update game.characters set enchant = enchant || jsonb_build_object(it.id, case when ok then n + 1 else 0 end) where id = c.id;
  if ok and n + 1 >= 7 then insert into game.chat (name, is_gm, kind, msg) values ('Sistema', true, 'sistema', c.name || ' encantou ' || it.name || ' para +' || (n + 1) || '!'); end if;
  return jsonb_build_object('ok', ok, 'level', case when ok then n + 1 else 0 end, 'item', it.id);
end $$;
revoke execute on function public.game_enchant(uuid, text) from public, anon;
grant execute on function public.game_enchant(uuid, text) to authenticated;
;

-- ===== 20261111235251 v6_enchant_16 =====
create or replace function public.game_enchant(p_char uuid, p_slot text) returns jsonb language plpgsql security definer set search_path = game, public as $$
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
end $$;
revoke execute on function public.game_enchant(uuid, text) from public, anon;
grant execute on function public.game_enchant(uuid, text) to authenticated;
;

-- ===== 20261112012050 v7_era_neon =====
insert into game.items (id,name,grade,type,slot,kind,data) values
('p_drone','Drone Companheiro',2,'pet',null,null,'{"icon":"🛸","unique":true,"comp":{"name":"Drone Companheiro","type":"pet","model":"x_drone","len":0.9,"lvl":40,"icon":"🛸","fx":{"crit":0.03},"hover":1.1,"neon":"#3af0ff"}}'::jsonb),
('m_hover','Moto Antigravidade',3,'mount',null,null,'{"icon":"🏍️","unique":true,"comp":{"name":"Moto Antigravidade","type":"mount","model":"n_rover_1","len":2.8,"speed":2.15,"hover":0.7,"neon":"#ff3ad8","lvl":52,"icon":"🏍️"}}'::jsonb),
('a_neon','Asas Holográficas',3,'wings',null,null,'{"icon":"💠","unique":true,"comp":{"name":"Asas Holográficas","type":"wings","color":"#3af0ff","lvl":52,"icon":"💠","fx":{"speed":0.05,"crit":0.02}}}'::jsonb),
('neon_espada','Lâmina de Plasma Ômega',3,'weapon','arma','espada','{"icon":"⚡","stats":{"patk":50},"unique":true,"relic":true,"sa":["trovao","furia"],"neon":"#3af0ff"}'::jsonb),
('neon_espadao','Montante de Fusão',3,'weapon','arma','espadao','{"icon":"🔆","stats":{"patk":50},"unique":true,"relic":true,"sa":["chama","furia"],"neon":"#ff5a3a"}'::jsonb),
('neon_arco','Arco Fotônico',3,'weapon','arma','arco','{"icon":"🏹","stats":{"patk":50},"unique":true,"relic":true,"sa":["trovao","precisao"],"neon":"#7aff5a"}'::jsonb),
('neon_adaga','Adagas de Íon',3,'weapon','arma','adaga','{"icon":"🗡️","stats":{"patk":50},"unique":true,"relic":true,"sa":["sangria","foco"],"neon":"#ff3ad8"}'::jsonb),
('neon_cajado','Cetro Quântico',3,'weapon','arma','cajado','{"icon":"🔮","stats":{"matk":56.3},"unique":true,"relic":true,"sa":["gelo","sabedoria"],"neon":"#a05aff"}'::jsonb),
('neon_traje','Traje Neon Ômega',3,'armor','armadura','leve','{"icon":"🦺","stats":{"pdef":42,"mdef":24,"spd":0.05},"unique":true,"neon":"#3af0ff"}'::jsonb),
('neon_visor','Visor Holográfico',3,'armor','elmo','leve','{"icon":"🥽","stats":{"pdef":10.6,"mdef":6},"unique":true,"neon":"#3af0ff","part":"elmo"}'::jsonb),
('neon_luvas','Luvas de Circuito',3,'armor','luvas','leve','{"icon":"🧤","stats":{"pdef":6.4,"mdef":3.6,"patk":7.2},"unique":true,"neon":"#3af0ff","part":"luvas"}'::jsonb),
('neon_botas','Botas Magnéticas',3,'armor','botas','leve','{"icon":"🥾","stats":{"pdef":6.4,"mdef":3.6,"spd":0.06},"unique":true,"neon":"#3af0ff","part":"botas"}'::jsonb),
('tr_drone_sent','Núcleo de Drone',3,'trophy',null,null,'{"icon":"🔋","fam":"drone_sent"}'::jsonb),
('tr_andarilho','Servomotor Gasto',3,'trophy',null,null,'{"icon":"⚙️","fam":"andarilho"}'::jsonb),
('tr_vigia','Lente de Vigia',3,'trophy',null,null,'{"icon":"🔭","fam":"vigia"}'::jsonb),
('tr_plasmoide','Gel de Plasma',3,'trophy',null,null,'{"icon":"🧪","fam":"plasmoide"}'::jsonb),
('tr_mecha_batedor','Placa de Blindagem',3,'trophy',null,null,'{"icon":"🔩","fam":"mecha_batedor"}'::jsonb),
('tr_colosso','Reator Sintético',3,'trophy',null,null,'{"icon":"☢️","fam":"colosso"}'::jsonb)
on conflict (id) do update set name=excluded.name, grade=excluded.grade, type=excluded.type, slot=excluded.slot, kind=excluded.kind, data=excluded.data;
insert into game.boss_drops (fam,item,qty,chance) values ('mecha_omega','neon_espada',1,0.22),('mecha_omega','neon_espadao',1,0.22),('mecha_omega','neon_arco',1,0.22),('mecha_omega','neon_adaga',1,0.22),('mecha_omega','neon_cajado',1,0.22),('mecha_omega','neon_traje',1,0.18),('mecha_omega','neon_visor',1,0.18),('mecha_omega','neon_luvas',1,0.18),('mecha_omega','neon_botas',1,0.18),('mecha_omega','a_neon',1,0.07),('mecha_omega','m_hover',1,0.05),('mecha_omega','p_drone',1,0.12),('mecha_omega','gema',3,1),('mecha_omega','fragmento',1,1) on conflict (fam,item) do update set chance=excluded.chance, qty=excluded.qty;
insert into game.teleports (id,name,x,z,lvl,cost) values ('lm:era_neon','Era Neon — Posto Neon',1900,1712,60,0),('portal:aurora','Vila Aurora',1508,2558,1,0) on conflict (id) do update set name=excluded.name, x=excluded.x, z=excluded.z, lvl=excluded.lvl, cost=excluded.cost;
create or replace function game.in_safe(px real, pz real) returns boolean language sql stable security definer set search_path to 'game','public' as $$
  select exists (select 1 from game.towns where (x - px) ^ 2 + (z - pz) ^ 2 < 70 * 70) or ((1900 - px) ^ 2 + (1712 - pz) ^ 2 < 20 * 20)
$$;
;

-- ===== 20261112023647 v9_clans_castles =====
create table if not exists game.clans(id uuid primary key default gen_random_uuid(), name text unique not null, tag text unique not null, leader uuid not null references game.characters(id) on delete cascade, level int not null default 1, points bigint not null default 0, bank bigint not null default 0, items jsonb not null default '{}', flag jsonb, notice text not null default '', created_at timestamptz not null default now());
create table if not exists game.clan_members(char_id uuid primary key references game.characters(id) on delete cascade, clan_id uuid not null references game.clans(id) on delete cascade, rank text not null default 'recruta', contrib bigint not null default 0, joined_at timestamptz not null default now());
create index if not exists clan_members_clan on game.clan_members(clan_id);
create table if not exists game.clan_invites(clan_id uuid references game.clans(id) on delete cascade, char_id uuid references game.characters(id) on delete cascade, by_name text, created_at timestamptz not null default now(), primary key(clan_id, char_id));
create table if not exists game.castles(id text primary key, name text not null, x real not null, z real not null, owner uuid references game.clans(id) on delete set null, since timestamptz);
alter table game.clans enable row level security; alter table game.clan_members enable row level security; alter table game.clan_invites enable row level security; alter table game.castles enable row level security;
insert into game.castles(id,name,x,z) values ('castelo_corvos','Castelo dos Corvos',1180,2250),('forte_bandido','Forte dos Saqueadores',420,1750),('castelo_sangue','Castelo do Sangue Eterno',2650,820) on conflict (id) do nothing;

-- requisitos para chegar ao nível N: pontos (missões de caça do clã), membros, aurum do tesouro e itens doados
create or replace function game.clan_req(l int) returns jsonb language sql immutable as $$
  select case l when 2 then '{"points":200,"members":2,"aurum":10000}'::jsonb when 3 then '{"points":800,"members":3,"aurum":30000}' when 4 then '{"points":2000,"members":5,"aurum":80000,"items":{"gema":5}}'
    when 5 then '{"points":5000,"members":6,"aurum":150000,"items":{"gema":10}}' when 6 then '{"points":10000,"members":8,"aurum":300000,"items":{"gema":15,"fragmento":3}}' when 7 then '{"points":20000,"members":10,"aurum":500000,"items":{"fragmento":6}}'
    when 8 then '{"points":35000,"members":12,"aurum":800000,"items":{"fragmento":10}}' when 9 then '{"points":55000,"members":15,"aurum":1200000,"items":{"gema":30,"fragmento":15}}' when 10 then '{"points":80000,"members":18,"aurum":2000000,"items":{"fragmento":25}}' else null end $$;
-- guerra de castelos: primeiro fim de semana de cada mês (sábado e domingo), das 16h às 22h de Brasília
create or replace function game.siege_open() returns boolean language sql stable as $$
  with t as (select now() at time zone 'America/Fortaleza' as n) select (extract(hour from n) between 16 and 21) and ((extract(dow from n) = 6 and extract(day from n) <= 7) or (extract(dow from n) = 0 and extract(day from n) between 2 and 8)) from t $$;
create or replace function game.siege_next() returns timestamptz language sql stable as $$
  with t as (select (now() at time zone 'America/Fortaleza')::date as d), c as (select g::date as s from t, generate_series(t.d, t.d + 45, interval '1 day') g where extract(dow from g) = 6 and extract(day from g) <= 7)
  select ((min(s) + time '16:00') at time zone 'America/Fortaleza') from c where (s + time '16:00') at time zone 'America/Fortaleza' > now() $$;

create or replace function public.game_clan_info(p_char uuid) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

create or replace function public.game_clan_create(p_char uuid, p_name text, p_tag text) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

create or replace function public.game_clan_invite(p_char uuid, p_name text) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
declare c game.characters; m game.clan_members; k game.clans; t game.characters;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice','general') then raise exception 'Só líder, vice ou general podem convidar'; end if;
  select * into k from game.clans where id = m.clan_id;
  select * into t from game.characters where lower(name) = lower(btrim(p_name)); if not found then raise exception 'Personagem não encontrado'; end if;
  if exists (select 1 from game.clan_members where char_id = t.id) then raise exception '% já está em um clã', t.name; end if;
  if (select count(*) from game.clan_members where clan_id = k.id) >= 8 + 4 * k.level then raise exception 'Clã cheio (limite % membros no nível %)', 8 + 4 * k.level, k.level; end if;
  insert into game.clan_invites(clan_id, char_id, by_name) values (k.id, t.id, c.name) on conflict do nothing;
  return public.game_clan_info(p_char);
end $$;

create or replace function public.game_clan_answer(p_char uuid, p_clan uuid, p_accept boolean) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

create or replace function public.game_clan_leave(p_char uuid) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
declare c game.characters; m game.clan_members; n int;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found then raise exception 'Você não está em um clã'; end if;
  select count(*) into n from game.clan_members where clan_id = m.clan_id;
  if m.rank = 'lider' then if n > 1 then raise exception 'Passe a liderança antes de sair (ou remova os membros para dissolver)'; end if; delete from game.clans where id = m.clan_id;
  else delete from game.clan_members where char_id = c.id; end if;
  return public.game_clan_info(p_char);
end $$;

create or replace function public.game_clan_manage(p_char uuid, p_target uuid, p_action text, p_rank text default null) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

create or replace function public.game_clan_donate(p_char uuid, p_aurum bigint, p_item text default null, p_qty int default 0) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
declare c game.characters; m game.clan_members;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found then raise exception 'Você não está em um clã'; end if;
  if coalesce(p_aurum, 0) > 0 then if c.aurum < p_aurum then raise exception 'Aurum insuficiente'; end if;
    update game.characters set aurum = aurum - p_aurum where id = c.id; update game.clans set bank = bank + p_aurum where id = m.clan_id; update game.clan_members set contrib = contrib + p_aurum / 100 where char_id = c.id; end if;
  if p_item is not null and p_qty > 0 then if p_item not in ('gema','fragmento') then raise exception 'O clã aceita apenas gemas e fragmentos'; end if;
    perform game.inv_take(c.id, p_item, p_qty);
    update game.clans set items = jsonb_set(items, array[p_item], to_jsonb(coalesce((items->>p_item)::int, 0) + p_qty)) where id = m.clan_id; update game.clan_members set contrib = contrib + p_qty * 50 where char_id = c.id; end if;
  return public.game_clan_info(p_char);
end $$;

create or replace function public.game_clan_levelup(p_char uuid) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

create or replace function public.game_clan_set(p_char uuid, p_flag jsonb default null, p_notice text default null) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
declare c game.characters; m game.clan_members; k game.clans;
begin
  c := game.ch(p_char); select * into m from game.clan_members where char_id = c.id; if not found or m.rank not in ('lider','vice') then raise exception 'Só o líder ou o vice alteram isso'; end if;
  select * into k from game.clans where id = m.clan_id;
  if p_flag is not null then if k.level < 3 then raise exception 'A bandeira é liberada no nível 3 do clã'; end if; if m.rank <> 'lider' then raise exception 'Só o líder define a bandeira'; end if;
    update game.clans set flag = jsonb_build_object('e', left(p_flag->>'e', 8), 'c', left(p_flag->>'c', 9)) where id = k.id; end if;
  if p_notice is not null then update game.clans set notice = left(p_notice, 200) where id = k.id; end if;
  return public.game_clan_info(p_char);
end $$;

create or replace function public.game_clan_capture(p_char uuid, p_castle text) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;

-- abate com pontos de clã: 1 por monstro, 25 por chefe (as regras anti-trapaça do abate continuam valendo)
create or replace function public.game_kill3(p_char uuid, p_mob_level int, p_boss boolean, p_fam text) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
declare r jsonb; cid uuid; pts int := case when p_boss then 25 else 1 end;
begin
  r := public.game_kill2(p_char, p_mob_level, p_boss, p_fam);
  select clan_id into cid from game.clan_members where char_id = p_char;
  if cid is not null then update game.clans set points = points + pts where id = cid; update game.clan_members set contrib = contrib + pts where char_id = p_char; r := r || jsonb_build_object('clan_pts', pts); end if;
  return r;
end $$;

do $$ declare f text; begin for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('game_clan_info','game_clan_create','game_clan_invite','game_clan_answer','game_clan_leave','game_clan_manage','game_clan_donate','game_clan_levelup','game_clan_set','game_clan_capture','game_kill3') loop
  execute 'revoke all on function ' || f || ' from public, anon'; execute 'grant execute on function ' || f || ' to authenticated, service_role'; end loop; end $$;
;

-- ===== 20261112032533 v11_armas_novas =====
with k(kind, base, mult, nm, stat, inp) as (values
  ('cetro','cajado',0.86,'Cetro Arcano','matk','{"tabua":3,"tecido":3,"barra":2}'::jsonb), ('punhal','espada',0.9,'Adaga','patk','{"barra":3,"couro":1}'), ('duplas','espada',0.95,'Espadas Gêmeas','patk','{"barra":10,"couro":3}'), ('garras','espada',0.92,'Garras','patk','{"barra":6,"couro":3}')),
gr(g, sfx, gn) as (values (0,'ng','Rústico'),(1,'d','de Bronze'),(2,'c','de Aço'),(3,'b','Azurita'),(4,'a','Rubro'),(5,'s','Celestial')),
ins as (insert into game.items (id,name,grade,type,slot,kind,data)
  select k.kind||'_'||gr.sfx, k.nm||' '||gr.gn, gr.g, 'weapon', 'arma', k.kind, jsonb_build_object('unique', false, 'stats', jsonb_build_object(k.stat, round(((b.data->'stats'->>k.stat)::numeric * k.mult), 1)))
  from k cross join gr join game.items b on b.id = k.base||'_'||gr.sfx
  on conflict (id) do update set name=excluded.name, data=excluded.data, kind=excluded.kind returning 1)
insert into game.recipes (id,out_item,out_qty,station,prof,grade,inputs,xp)
  select k.kind||'_'||gr.sfx, k.kind||'_'||gr.sfx, 1, 'forja', 'forja', gr.g,
    (select jsonb_object_agg(e.key||'_'||gr.sfx, e.value) from jsonb_each(k.inp) e) || case when gr.g >= 5 then '{"gema":2,"fragmento":2}'::jsonb when gr.g >= 3 then '{"gema":1}' else '{}' end, 22 * (gr.g + 1)
  from k cross join gr on conflict (id) do update set inputs=excluded.inputs, xp=excluded.xp;
insert into game.items (id,name,grade,type,slot,kind,data)
  select 'egide_'||right(b.id, length(b.id) - 7), 'Égide Arcana '||substring(b.name from 8), b.grade, 'armor', 'escudo', 'egide', jsonb_build_object('unique', false, 'stats', jsonb_build_object('pdef', round((b.data->'stats'->>'pdef')::numeric / 2, 1), 'mdef', round((b.data->'stats'->>'mdef')::numeric * 3, 1), 'mp', round((b.data->'stats'->>'hp')::numeric * 1.4)))
  from game.items b where b.id ~ '^escudo_(ng|d|c|b|a|s)$' on conflict (id) do update set name=excluded.name, data=excluded.data;
insert into game.recipes (id,out_item,out_qty,station,prof,grade,inputs,xp)
  select 'egide_'||s, 'egide_'||s, 1, 'forja', 'forja', g, jsonb_build_object('tecido_'||s, 4, 'barra_'||s, 2) || case when g >= 3 then '{"gema":1}'::jsonb else '{}' end, 16 * (g + 1)
  from (values (0,'ng'),(1,'d'),(2,'c'),(3,'b'),(4,'a'),(5,'s')) v(g, s) on conflict (id) do update set inputs=excluded.inputs, xp=excluded.xp;
insert into game.shop (item_id, price) values ('cetro_ng',300),('punhal_ng',300),('duplas_ng',300),('garras_ng',300),('egide_ng',200) on conflict (item_id) do update set price=excluded.price;
;

-- ===== 20261112104942 v13_gm_edit =====
-- GM: editar personagem (raça, tipo, gênero, classe) — próprio ou de outro jogador
create or replace function public.game_gm_edit(p_char uuid, p_alvo text, p_race text, p_type text, p_gender text, p_class text) returns jsonb language plpgsql security definer set search_path to 'game','public' as $$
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
end $$;
revoke all on function public.game_gm_edit(uuid,text,text,text,text,text) from public, anon; grant execute on function public.game_gm_edit(uuid,text,text,text,text,text) to authenticated, service_role;
;

-- ===== 20261114121108 fase1_validacao_servidor =====
create table if not exists game.cidades (
  id text primary key, name text not null, x real not null, z real not null,
  band int not null, lvl_min int not null, lvl_max int not null,
  size text not null default 'media', special text not null default '', spots jsonb not null default '[]');
create table if not exists game.mob_fams (id text primary key, name text not null, band int not null, boss boolean not null default false);
create table if not exists game.alertas (id bigserial primary key, char_id uuid, kind text not null, data jsonb not null default '{}', created_at timestamptz not null default now());
alter table game.cidades enable row level security;
alter table game.mob_fams enable row level security;
alter table game.alertas enable row level security;
alter table game.characters add column if not exists pos_at timestamptz;
alter table game.characters add column if not exists kills jsonb not null default '{}';
alter table game.characters add column if not exists boss_cd jsonb not null default '{}';
alter table game.characters add column if not exists qbase jsonb not null default '{}';

create or replace function game.zone_at(px real, pz real) returns jsonb
language plpgsql stable set search_path = '' as $$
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
end $$;

create or replace function game.max_hpmp(c game.characters) returns jsonb
language plpgsql stable set search_path = '' as $$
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
end $$;

create or replace function public.game_save2(p_char uuid, p_x real, p_z real, p_hp real, p_mp real) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c game.characters; gm boolean; mx jsonb; secs real; dist real; allow real; nx real; nz real;
begin
  c := game.ch(p_char);
  gm := game.gm_ok(c);
  nx := greatest(5, least(2995, p_x)); nz := greatest(5, least(2995, p_z));
  secs := least(3600, extract(epoch from (now() - coalesce(c.pos_at, now() - interval '1 hour'))));
  dist := sqrt((nx - c.x)^2 + (nz - c.z)^2);
  allow := 40 + 14 * secs;
  if not gm and dist > allow then
    insert into game.alertas (char_id, kind, data) values (c.id, 'movimento', jsonb_build_object('de', jsonb_build_array(c.x, c.z), 'para', jsonb_build_array(nx, nz), 'dist', round(dist), 'segundos', round(secs)));
    update game.characters set pos_at = now() where id = c.id;
    return jsonb_build_object('ok', false, 'motivo', 'movimento', 'x', c.x, 'z', c.z);
  end if;
  mx := game.max_hpmp(c);
  update game.characters set x = nx, z = nz, pos_at = now(),
    hp = greatest(0, least(p_hp, ((mx->>'hp')::real) * 1.15 + 50)),
    mp = greatest(0, least(p_mp, ((mx->>'mp')::real) * 1.15 + 50))
  where id = c.id;
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.game_kill4(p_char uuid, p_fam text, p_x real, p_z real, p_spot text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c game.characters; gm boolean; f game.mob_fams; z jsonb; secs real; lv int; sp jsonb; t game.cidades; key text; r jsonb;
begin
  c := game.ch(p_char);
  gm := game.gm_ok(c);
  select * into f from game.mob_fams where id = p_fam;
  if not found then raise exception 'Monstro desconhecido'; end if;
  secs := least(3600, extract(epoch from (now() - coalesce(c.pos_at, now() - interval '1 hour'))));
  if not gm and sqrt((p_x - c.x)^2 + (p_z - c.z)^2) > 70 + 14 * secs then
    insert into game.alertas (char_id, kind, data) values (c.id, 'abate_longe', jsonb_build_object('fam', p_fam, 'em', jsonb_build_array(p_x, p_z), 'pos', jsonb_build_array(c.x, c.z), 'segundos', round(secs)));
    raise exception 'Posição fora de sincronia';
  end if;
  z := game.zone_at(p_x, p_z);
  if z is null then raise exception 'Zona desconhecida'; end if;
  if not gm and (z->>'safe')::boolean then raise exception 'Não há monstros dentro da cidade'; end if;
  if not gm and f.band <> (z->>'band')::int then
    insert into game.alertas (char_id, kind, data) values (c.id, 'familia_fora', jsonb_build_object('fam', p_fam, 'band', f.band, 'zona', z));
    raise exception 'Este monstro não vive nesta região';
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
      raise exception 'Chefe fora do seu ponto de caça';
    end if;
    if key is not null and not gm and coalesce((c.boss_cd->>key)::timestamptz, '-infinity') > now() - interval '290 seconds' then
      raise exception 'Este chefe ainda não voltou';
    end if;
    if key is not null then update game.characters set boss_cd = boss_cd || jsonb_build_object(key, now()) where id = c.id; end if;
  end if;
  r := public.game_kill3(p_char, lv, f.boss, p_fam);
  update game.characters set kills = kills || jsonb_build_object(p_fam, coalesce((kills->>p_fam)::int, 0) + 1) where id = c.id;
  return r || jsonb_build_object('L', lv);
end $$;

create or replace function public.game_quest_accept(p_char uuid, p_quest text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c game.characters; qq game.quests; fam text;
begin
  c := game.ch(p_char);
  select * into qq from game.quests where id = p_quest;
  if not found then raise exception 'Missão inexistente'; end if;
  fam := qq.goal->>'fam';
  update game.characters set qbase = qbase || jsonb_build_object(p_quest, jsonb_build_object('n', coalesce((kills->>fam)::int, 0), 'at', now())) where id = c.id;
  return jsonb_build_object('ok', true, 'base', coalesce((c.kills->>fam)::int, 0));
end $$;

create or replace function public.game_quest_done2(p_char uuid, p_quest text) returns jsonb
language plpgsql security definer set search_path = '' as $$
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
end $$;

revoke all on function public.game_save2(uuid, real, real, real, real) from public, anon;
revoke all on function public.game_kill4(uuid, text, real, real, text) from public, anon;
revoke all on function public.game_quest_accept(uuid, text) from public, anon;
revoke all on function public.game_quest_done2(uuid, text) from public, anon;
grant execute on function public.game_save2(uuid, real, real, real, real) to authenticated;
grant execute on function public.game_kill4(uuid, text, real, real, text) to authenticated;
grant execute on function public.game_quest_accept(uuid, text) to authenticated;
grant execute on function public.game_quest_done2(uuid, text) to authenticated;
revoke all on function game.zone_at(real, real) from public, anon, authenticated;
revoke all on function game.max_hpmp(game.characters) from public, anon, authenticated;

insert into game.cidades (id,name,x,z,band,lvl_min,lvl_max,size,special,spots) values
('aurora','Vila Aurora',1500,2550,0,1,19,'media','','[{"name": "Campos do Amanhecer", "x": 1246, "z": 2458, "lvl": 10}, {"name": "Bosque dos Javalis", "x": 1734, "z": 2415, "lvl": 10}]'::jsonb),
('dourado','Vale Dourado',650,2050,1,20,39,'grande','','[{"name": "Planície dos Bandidos", "x": 515, "z": 2284, "lvl": 30}, {"name": "Ninho das Aranhas", "x": 558, "z": 1796, "lvl": 30}]'::jsonb),
('pedra','Pedra Alta',2350,1950,2,40,51,'media','','[{"name": "Pedreira dos Golens", "x": 2485, "z": 2184, "lvl": 46}, {"name": "Cripta Esquecida", "x": 2485, "z": 1716, "lvl": 46}]'::jsonb),
('sylvar','Sylvar',1500,1450,3,52,60,'media','arvore','[{"name": "Coração da Mata", "x": 1754, "z": 1542, "lvl": 56}, {"name": "Vale Espectral", "x": 1246, "z": 1542, "lvl": 56}]'::jsonb),
('rubra','Cidadela Rubra',650,800,4,61,75,'grande','','[{"name": "Deserto Escarlate", "x": 500, "z": 917, "lvl": 68}, {"name": "Fenda Demoníaca", "x": 697, "z": 534, "lvl": 68}]'::jsonb),
('celeste','Bastião Celeste',2350,650,5,76,80,'media','montanha','[{"name": "Ninho dos Dragões", "x": 2303, "z": 916, "lvl": 78}, {"name": "Ruínas de Aeternum", "x": 2176, "z": 443, "lvl": 78}]'::jsonb),
('presas','Clã das Presas',1000,1500,1,20,39,'media','','[]'::jsonb),
('umbraval','Umbraval',2150,1300,3,52,60,'media','caverna','[]'::jsonb),
('pico','Pico do Dragão',1450,420,4,61,75,'media','montanha','[]'::jsonb),
('noctis','Castelo Noctis',2720,1150,5,76,80,'grande','','[]'::jsonb),
('glacial','Fortaleza Glacial',330,330,5,76,80,'media','frio','[]'::jsonb),
('capital','Valtheria Real',1500,1985,0,1,30,'capital','','[]'::jsonb),
('porto','Porto Maré-Alta',2390,2440,2,40,51,'grande','praia','[]'::jsonb),
('coralis','Ilha de Coralis',2560,2790,2,40,51,'media','ilha','[]'::jsonb),
('abissal','Abissália',2290,2800,0,1,19,'media','submarina','[]'::jsonb)
on conflict (id) do update set name=excluded.name,x=excluded.x,z=excluded.z,band=excluded.band,lvl_min=excluded.lvl_min,lvl_max=excluded.lvl_max,size=excluded.size,special=excluded.special,spots=excluded.spots;
insert into game.mob_fams (id,name,band,boss) values
('javali','Javali Selvagem',0,false),('lobo','Lobo Cinzento',0,false),('rei_javali','Rei Javali',0,true),
('bandido','Orc Bandido',1,false),('aranha','Aranha Gigante',1,false),('rainha','Rainha Aracnídea',1,true),
('golem','Golem de Pedra',2,false),('esqueleto','Esqueleto Guerreiro',2,false),('golem_anc','Golem Ancestral',2,true),
('ent','Ent Corrompido',3,false),('lobo_esp','Lobo Espectral',3,false),('ent_mil','Ent Milenar',3,true),
('demonio','Demônio Rubro',4,false),('lagarto','Lagarto Guerreiro',4,false),('senhor_dem','Senhor Demônio',4,true),
('dragonete','Dragonete',5,false),('caido','Cavaleiro Caído',5,false),('dragao','Dragão Celeste',5,true)
on conflict (id) do update set name=excluded.name,band=excluded.band,boss=excluded.boss;
;

-- ===== 20261114121155 fase1_kill4_guarda_alertas =====
create or replace function public.game_kill4(p_char uuid, p_fam text, p_x real, p_z real, p_spot text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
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
end $$;
;

-- ===== 20261114121237 fase1_portais_save2 =====
create table if not exists game.portais (id text primary key, ax real not null, az real not null, bx real not null, bz real not null);
alter table game.portais enable row level security;
insert into game.portais values
 ('abissal_porto', 2290, 2822, 2390, 2560),
 ('coralis_abissal', 2572, 2798, 2290, 2828)
on conflict (id) do update set ax=excluded.ax, az=excluded.az, bx=excluded.bx, bz=excluded.bz;

create or replace function public.game_save2(p_char uuid, p_x real, p_z real, p_hp real, p_mp real) returns jsonb
language plpgsql security definer set search_path = '' as $$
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
    hp = greatest(0, least(p_hp, ((mx->>'hp')::real) * 1.15 + 50)),
    mp = greatest(0, least(p_mp, ((mx->>'mp')::real) * 1.15 + 50))
  where id = c.id;
  return jsonb_build_object('ok', true);
end $$;
;

set session_replication_role = origin;
