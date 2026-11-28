-- PEDIDO-CLAUDE 004 (22/11/2026): limite de ritmo de abates. SÓ no projeto de testes valtheria-testes.
create table if not exists game.ritmo_abate (
  char_id uuid primary key references game.characters(id) on delete cascade,
  ultimo timestamptz not null default '-infinity',
  janela_ini timestamptz not null default now(),
  n_janela int not null default 0,
  recusados int not null default 0
);
alter table game.ritmo_abate enable row level security;
revoke all on game.ritmo_abate from anon, authenticated;

-- intervalo mínimo 0,8 s; no máximo 70 abates por janela de 60 s.
-- O cliente espaça os avisos em 1,0 s (habilidade em área: os abates entram em fila), então o jogador honesto nunca bate no limite.
create or replace function game.ritmo_ok(p_char uuid, p_fam text) returns text
language plpgsql security definer set search_path = '' as $$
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
end $$;
revoke all on function game.ritmo_ok(uuid, text) from public, anon, authenticated;

-- game_kill5 = mesma função de antes, com a trava de ritmo ANTES de qualquer recompensa
do $$
declare d text;
begin
  d := pg_get_functiondef('public.game_kill5(uuid,text,real,real,text)'::regprocedure);
  if position('game.ritmo_ok' in d) = 0 then
    d := replace(d, E'begin\n  r := public.game_kill4(p_char, p_fam, p_x, p_z, p_spot);',
      E'begin\n  perform game.ch(p_char);\n  if not game.gm_ok(game.ch(p_char)) then\n    declare mot text := game.ritmo_ok(p_char, p_fam);\n    begin\n      if mot is not null then return jsonb_build_object(''recusado'', mot); end if;\n    end;\n  end if;\n  r := public.game_kill4(p_char, p_fam, p_x, p_z, p_spot);');
    if position('game.ritmo_ok' in d) = 0 then raise exception 'trecho de game_kill5 não encontrado'; end if;
    execute d;
  end if;
end $$;

-- funções internas de recompensa: só por dentro do servidor (o cliente de teste usa game_kill5)
revoke execute on function public.game_kill(uuid, integer, boolean) from authenticated, anon, public;
revoke execute on function public.game_kill2(uuid, integer, boolean, text) from authenticated, anon, public;
revoke execute on function public.game_kill3(uuid, integer, boolean, text) from authenticated, anon, public;
revoke execute on function public.game_kill4(uuid, text, real, real, text) from authenticated, anon, public;
grant execute on function public.game_kill5(uuid, text, real, real, text) to authenticated;
