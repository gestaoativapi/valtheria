-- PEDIDO 006 (23/11/2026): PvP com o servidor como autoridade. SÓ no projeto de testes.
alter table game.characters add column if not exists hit_pvp_at timestamptz;

create table if not exists game.pvp_cd (
  char_id uuid not null references game.characters(id) on delete cascade,
  skill text not null,
  ate timestamptz not null,
  primary key (char_id, skill)
);
alter table game.pvp_cd enable row level security;
revoke all on game.pvp_cd from anon, authenticated;

create or replace function public.game_pvp2(p_char uuid, p_target uuid, p_skill text default null)
returns jsonb language plpgsql security definer set search_path = 'game', 'public' as $$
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
end $$;
revoke all on function public.game_pvp2(uuid, uuid, text) from public, anon;
grant execute on function public.game_pvp2(uuid, uuid, text) to authenticated;
revoke execute on function public.game_pvp(uuid, uuid, real) from authenticated, anon, public;

-- game_save2: depois de levar golpe de jogador (20 s), a vida salva pelo cliente não pode subir acima da do servidor + regeneração
do $$ declare d text; begin
  d := pg_get_functiondef('public.game_save2(uuid,real,real,real,real)'::regprocedure);
  if position('hit_pvp_at' in d) = 0 then
    d := replace(d, E'    hp = greatest(0, least(p_hp, ((mx->>''hp'')::real) * 1.15 + 50)),',
      E'    hp = greatest(0, least(p_hp, ((mx->>''hp'')::real) * 1.15 + 50,\n      case when c.hit_pvp_at > now() - interval ''20 seconds'' then c.hp + ((mx->>''hp'')::real) * 0.01 * greatest(1, secs) else 1e9 end)),');
    if position('hit_pvp_at' in d) = 0 then raise exception 'trecho de game_save2 não encontrado'; end if;
    execute d;
  end if;
end $$;
