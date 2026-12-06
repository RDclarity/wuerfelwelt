-- Würfelwelt: Konten mit Name + Passwort (ohne E-Mail)
-- Ein Konto zeigt auf einen Spielcode; der Spielstand selbst liegt in wuerfelwelt.saves.
-- Passwörter werden nur als bcrypt-Hash gespeichert. Nach 8 Fehlversuchen 10 Minuten Sperre.

create table if not exists wuerfelwelt.accounts (
  name_key     text primary key,          -- Name in Kleinbuchstaben (eindeutig)
  display_name text not null,
  pass_hash    text not null,
  code         text not null,
  failed       int  not null default 0,
  locked_until timestamptz,
  created_at   timestamptz not null default now()
);
alter table wuerfelwelt.accounts enable row level security;
revoke all on wuerfelwelt.accounts from public, anon, authenticated;

create or replace function public.wuerfelwelt_register(p_name text, p_pass text, p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  n text := trim(coalesce(p_name, ''));
begin
  if n !~ '^[A-Za-zÄÖÜäöüß0-9_ -]{3,20}$' then
    return jsonb_build_object('error', 'Der Name braucht 3 bis 20 Buchstaben oder Zahlen.');
  end if;
  if length(coalesce(p_pass, '')) < 4 or length(p_pass) > 72 then
    return jsonb_build_object('error', 'Das Passwort braucht mindestens 4 Zeichen.');
  end if;
  if coalesce(p_code, '') !~ '^[A-Z0-9]{16}$' then
    return jsonb_build_object('error', 'Ungültiger Spielcode.');
  end if;
  if exists (select 1 from wuerfelwelt.accounts where name_key = lower(n)) then
    return jsonb_build_object('error', 'Diesen Namen gibt es schon. Nimm einen anderen.');
  end if;
  insert into wuerfelwelt.accounts (name_key, display_name, pass_hash, code)
  values (lower(n), n, extensions.crypt(p_pass, extensions.gen_salt('bf', 8)), p_code);
  return jsonb_build_object('name', n);
exception when unique_violation then
  return jsonb_build_object('error', 'Diesen Namen gibt es schon. Nimm einen anderen.');
end;
$$;

create or replace function public.wuerfelwelt_login(p_name text, p_pass text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  a wuerfelwelt.accounts%rowtype;
begin
  select * into a from wuerfelwelt.accounts where name_key = lower(trim(coalesce(p_name, '')));
  if not found then
    return jsonb_build_object('error', 'Name oder Passwort falsch.');
  end if;
  if a.locked_until is not null and a.locked_until > now() then
    return jsonb_build_object('error', 'Zu viele Versuche. Bitte warte 10 Minuten.');
  end if;
  if a.pass_hash <> extensions.crypt(coalesce(p_pass, ''), a.pass_hash) then
    update wuerfelwelt.accounts
       set failed       = case when failed >= 7 then 0 else failed + 1 end,
           locked_until = case when failed >= 7 then now() + interval '10 minutes' else locked_until end
     where name_key = a.name_key;
    return jsonb_build_object('error', 'Name oder Passwort falsch.');
  end if;
  update wuerfelwelt.accounts set failed = 0, locked_until = null where name_key = a.name_key;
  return jsonb_build_object('name', a.display_name, 'code', a.code);
end;
$$;

revoke all on function public.wuerfelwelt_register(text, text, text) from public;
revoke all on function public.wuerfelwelt_login(text, text) from public;
grant execute on function public.wuerfelwelt_register(text, text, text) to anon, authenticated;
grant execute on function public.wuerfelwelt_login(text, text) to anon, authenticated;
