-- Ranking globalny Pixelarium.
-- Uruchom całość raz w Supabase → SQL Editor → New query → Run.
-- Przeglądarka nie ma bezpośredniego dostępu do tabeli (RLS bez polityk),
-- tylko do dwóch funkcji poniżej. Moderacja nicków: Table Editor → ranking.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.ranking (
  id          text primary key,
  secret_hash text not null,
  nick        text not null,
  total       double precision not null default 0,
  updated_at  timestamptz not null default now()
);
create index if not exists ranking_total_idx on public.ranking (total desc);
alter table public.ranking enable row level security;
revoke all on public.ranking from anon, authenticated;

-- Zapis wyniku. Pierwsze wysłanie zakłada gracza; kolejne muszą podać ten sam sekret.
-- Wynik może tylko rosnąć (po RESECIE zostaje rekord).
create or replace function public.ranking_submit(p_id text, p_secret text, p_nick text, p_total double precision)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  h text;
  old_hash text;
begin
  if p_id is null or length(p_id) not between 16 and 64 or p_secret is null or length(p_secret) < 32 then
    raise exception 'bad id';
  end if;
  p_nick := left(btrim(regexp_replace(coalesce(p_nick, ''), '\s+', ' ', 'g')), 16);
  if p_nick = '' then raise exception 'bad nick'; end if;
  if p_total is null or p_total < 0 or p_total > 1e40 or p_total = 'NaN'::float8 then
    raise exception 'bad total';
  end if;

  h := encode(digest(p_secret, 'sha256'), 'hex');
  select secret_hash into old_hash from ranking where id = p_id;
  if not found then
    insert into ranking (id, secret_hash, nick, total) values (p_id, h, p_nick, p_total);
  elsif old_hash <> h then
    raise exception 'bad secret';
  else
    update ranking set nick = p_nick, total = greatest(total, p_total), updated_at = now() where id = p_id;
  end if;
end $$;

-- Odczyt: top 50 (bez id i sekretów), liczba graczy i miejsce pytającego.
create or replace function public.ranking_get(p_id text)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select json_build_object(
    'top', (select coalesce(json_agg(t), '[]'::json) from (
              select id = p_id as me, nick, total from ranking
              order by total desc, updated_at asc limit 50) t),
    'count', (select count(*) from ranking),
    'me', (select json_build_object(
              'pos', (select count(*) + 1 from ranking o where o.total > r.total),
              'total', r.total)
           from ranking r where r.id = p_id)
  );
$$;

revoke execute on function public.ranking_submit(text, text, text, double precision) from public;
revoke execute on function public.ranking_get(text) from public;
grant execute on function public.ranking_submit(text, text, text, double precision) to anon, authenticated;
grant execute on function public.ranking_get(text) to anon, authenticated;
