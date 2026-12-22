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
