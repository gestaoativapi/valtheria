create or replace function public.game_class_change2(p_char uuid, p_class text) returns jsonb
language plpgsql security definer set search_path = '' as $$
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
end $$;
