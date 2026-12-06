-- Würfelwelt: EINE gemeinsame Welt für alle Spieler.
-- Die Grundwelt wird im Spiel immer gleich erzeugt (fester Startwert).
-- Hier stehen nur die Änderungen: jeder abgebaute oder gesetzte Block.

create table if not exists wuerfelwelt.world_edits (
  x          smallint not null,
  y          smallint not null,
  z          smallint not null,
  id         smallint not null,
  updated_at timestamptz not null default now(),
  primary key (x, y, z)
);
alter table wuerfelwelt.world_edits enable row level security;
revoke all on wuerfelwelt.world_edits from public, anon, authenticated;

-- Einen Block ändern (0 = Luft). Grundgestein (y = 0, id 11) ist tabu.
create or replace function public.wuerfelwelt_world_edit(p_x int, p_y int, p_z int, p_id int)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_x < 0 or p_x >= 96 or p_z < 0 or p_z >= 96 or p_y < 1 or p_y >= 48
     or p_id < 0 or p_id > 14 or p_id = 11 then
    return false;
  end if;
  insert into wuerfelwelt.world_edits (x, y, z, id) values (p_x, p_y, p_z, p_id)
  on conflict (x, y, z) do update set id = excluded.id, updated_at = now();
  return true;
end;
$$;

-- Alle Änderungen holen: [[x,y,z,id], ...]
create or replace function public.wuerfelwelt_world_edits()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_array(x, y, z, id)), '[]'::jsonb) from wuerfelwelt.world_edits;
$$;

revoke all on function public.wuerfelwelt_world_edit(int, int, int, int) from public;
revoke all on function public.wuerfelwelt_world_edits() from public;
grant execute on function public.wuerfelwelt_world_edit(int, int, int, int) to anon, authenticated;
grant execute on function public.wuerfelwelt_world_edits() to anon, authenticated;
