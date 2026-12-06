-- Würfelwelt: Online-Spielstände
-- Liegt in einem eigenen Schema "wuerfelwelt", getrennt von allen anderen Tabellen des Projekts.
-- Zugriff von außen nur über die zwei Funktionen unten, und nur mit dem passenden Spielcode.
-- Gespeichert wird nur ein Hash des Codes, nie der Code selbst.

create schema if not exists wuerfelwelt;
revoke all on schema wuerfelwelt from public, anon, authenticated;

create table if not exists wuerfelwelt.saves (
  code_hash  text primary key,
  data       jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table wuerfelwelt.saves enable row level security;
revoke all on wuerfelwelt.saves from public, anon, authenticated;

-- Spielstand speichern (legt ihn an oder überschreibt ihn)
create or replace function public.wuerfelwelt_save(p_code text, p_data jsonb)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_code is null or p_code !~ '^[A-Z0-9]{16}$' then
    raise exception 'Ungültiger Spielcode';
  end if;
  if pg_column_size(p_data) > 800000 then
    raise exception 'Spielstand zu groß';
  end if;
  insert into wuerfelwelt.saves (code_hash, data)
  values (encode(extensions.digest(p_code, 'sha256'), 'hex'), p_data)
  on conflict (code_hash) do update
    set data = excluded.data, updated_at = now();
  return true;
end;
$$;

-- Spielstand laden
create or replace function public.wuerfelwelt_load(p_code text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select data from wuerfelwelt.saves
  where p_code ~ '^[A-Z0-9]{16}$'
    and code_hash = encode(extensions.digest(p_code, 'sha256'), 'hex');
$$;

revoke all on function public.wuerfelwelt_save(text, jsonb) from public;
revoke all on function public.wuerfelwelt_load(text) from public;
grant execute on function public.wuerfelwelt_save(text, jsonb) to anon, authenticated;
grant execute on function public.wuerfelwelt_load(text) to anon, authenticated;
