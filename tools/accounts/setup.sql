-- CR8V Station accounts. Paste all of this once into Supabase: SQL Editor, New
-- query, Run. Running it again is fine and keeps everybody's data.
--
-- Supabase keeps the emails and passwords (only as hashes) by itself. This adds
-- two tables: who has which name, and one save per person. Nobody can read or
-- write either table directly, except each person their own rows; every change
-- goes through the functions below, which check it.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  made timestamptz not null default now()
);
create table if not exists public.saves (
  id uuid primary key references auth.users (id) on delete cascade,
  version integer not null default 1,
  device text not null default '',
  at timestamptz not null default now(),
  data text not null
);

-- "Da_Rius", "darius" and "DARIUS " are one name.
create or replace function public.plain_name(wanted text) returns text
language sql immutable set search_path = '' as $$
  select lower(regexp_replace(wanted, '[ ._-]', '', 'g'))
$$;
create unique index if not exists profiles_one_name on public.profiles (public.plain_name(name));

alter table public.profiles enable row level security;
alter table public.saves enable row level security;
revoke all on public.profiles, public.saves from anon, authenticated;
grant select on public.profiles, public.saves to authenticated;
drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles for select to authenticated using ((select auth.uid()) = id);
drop policy if exists "own save" on public.saves;
create policy "own save" on public.saves for select to authenticated using ((select auth.uid()) = id);

create or replace function public.good_name(wanted text) returns boolean
language sql immutable set search_path = '' as $$
  select coalesce(wanted ~ '^[A-Za-z0-9][A-Za-z0-9 ._-]{0,16}[A-Za-z0-9]$' and length(public.plain_name(wanted)) >= 2, false)
$$;

-- Asked before signing up, so anybody may: "free", "taken" or "bad".
create or replace function public.name_state(wanted text) returns text
language sql stable security definer set search_path = '' as $$
  select case when not public.good_name(wanted) then 'bad'
    when exists (select 1 from public.profiles p where public.plain_name(p.name) = public.plain_name(wanted) and p.id is distinct from auth.uid()) then 'taken'
    else 'free' end
$$;

create or replace function public.claim_name(wanted text) returns text
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '42501'; end if;
  if not public.good_name(wanted) then return 'bad'; end if;
  insert into public.profiles (id, name) values (auth.uid(), wanted)
    on conflict (id) do update set name = excluded.name;
  return 'free';
exception when unique_violation then return 'taken';
end $$;

-- Stores the save if the caller knew the newest one ("base" is its number, 0
-- for none). Answers the new number, or minus the number that is there, so two
-- computers can never write over each other without noticing.
create or replace function public.put_save(base integer, made_on text, body text) returns integer
language plpgsql security definer set search_path = '' as $$
declare now_at integer;
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '42501'; end if;
  if body is null or octet_length(body) > 1500000 then raise exception 'too large' using errcode = '22001'; end if;
  if base = 0 then
    insert into public.saves (id, device, data) values (auth.uid(), left(coalesce(made_on, ''), 40), body)
      on conflict (id) do nothing returning version into now_at;
  else
    update public.saves set version = version + 1, device = left(coalesce(made_on, ''), 40), at = now(), data = body
      where id = auth.uid() and version = base returning version into now_at;
  end if;
  if now_at is not null then return now_at; end if;
  return -coalesce((select version from public.saves where id = auth.uid()), 0);
end $$;

-- Everything about the caller goes: login, name and save.
create or replace function public.delete_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '42501'; end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.plain_name(text), public.good_name(text), public.name_state(text), public.claim_name(text), public.put_save(integer, text, text), public.delete_account() from public, anon, authenticated;
grant execute on function public.name_state(text) to anon, authenticated;
grant execute on function public.claim_name(text), public.put_save(integer, text, text), public.delete_account() to authenticated;
notify pgrst, 'reload schema';
