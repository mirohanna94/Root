-- Root: tables and per-user privacy. Already applied to the Supabase project; kept here for reference.

create table public.habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  icon text not null default 'star',
  grp text not null check (grp in ('morning','night')),
  sort integer not null default 0,
  countable boolean not null default false,
  created_at timestamptz not null default now()
);
create index habits_user_idx on public.habits (user_id);

create table public.quits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  since timestamptz not null default now(),
  best integer not null default 0,
  created_at timestamptz not null default now()
);
create index quits_user_idx on public.quits (user_id);

-- one row per user per day; done maps habit id -> number of taps (1 for plain habits, sets for countable ones)
create table public.days (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  d date not null,
  done jsonb not null default '{}'::jsonb,
  total integer not null default 0,
  count integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, d)
);

-- one row per user per day; entries maps the date text was written -> the text
create table public.journal (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  d date not null,
  entries jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (user_id, d)
);

alter table public.habits enable row level security;
alter table public.quits enable row level security;
alter table public.days enable row level security;
alter table public.journal enable row level security;

create policy "own habits" on public.habits for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own quits" on public.quits for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own days" on public.days for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own journal" on public.journal for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.habits, public.quits, public.days, public.journal from anon;

-- Sign-in handoff: the browser that opens the emailed link passes the fresh sign-in to the app that asked for it.
create table public.handoffs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  refresh_token text not null,
  created_at timestamptz not null default now()
);
alter table public.handoffs enable row level security;
revoke all on public.handoffs from anon, authenticated;

create or replace function public.put_handoff(p_id uuid, p_refresh text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if p_refresh is null or char_length(p_refresh) not between 6 and 400 then raise exception 'bad token'; end if;
  delete from public.handoffs where created_at < now() - interval '15 minutes' or user_id = auth.uid();
  insert into public.handoffs (id, user_id, refresh_token) values (p_id, auth.uid(), p_refresh);
end $$;

create or replace function public.claim_handoff(p_id uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare t text;
begin
  delete from public.handoffs where id = p_id and created_at > now() - interval '15 minutes'
    returning refresh_token into t;
  return t;
end $$;

revoke all on function public.put_handoff(uuid, text) from public, anon;
revoke all on function public.claim_handoff(uuid) from public;
grant execute on function public.put_handoff(uuid, text) to authenticated;
grant execute on function public.claim_handoff(uuid) to anon, authenticated;
