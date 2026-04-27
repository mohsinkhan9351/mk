-- Run this in Supabase SQL Editor for user-scoped app data sync tables.

create table if not exists public.user_cattle (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  name text not null default '',
  breed text not null default '',
  age integer not null default 0,
  muzzle_id text not null default '',
  health_score integer not null default 0,
  status text not null default 'healthy',
  location text not null default '',
  last_scan text not null default '',
  digital_twin_active boolean not null default false,
  alerts integer not null default 0,
  deleted boolean not null default false,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint,
  primary key (user_id, id)
);

create table if not exists public.user_alerts (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  cattle_id text not null default '',
  cattle_name text not null default '',
  cattle_breed text not null default '',
  type text not null default 'warning',
  title text not null default '',
  description text not null default '',
  time text not null default '',
  read boolean not null default false,
  action_required boolean not null default false,
  deleted boolean not null default false,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint,
  primary key (user_id, id)
);

create table if not exists public.user_cow_records (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  name text not null default '',
  breed text not null default '',
  age integer not null default 0,
  location text not null default '',
  embedding_vector jsonb not null default '[]'::jsonb,
  deleted boolean not null default false,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint,
  primary key (user_id, id)
);

create table if not exists public.user_health_logs (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  cow_id text not null default '',
  acoustic_result jsonb not null default '{}'::jsonb,
  skin_result jsonb not null default '{}'::jsonb,
  risk_score double precision not null default 0,
  risk_level text not null default '',
  health_status text not null default '',
  recommendations text not null default '',
  timestamp_ms bigint not null default (extract(epoch from now()) * 1000)::bigint,
  deleted boolean not null default false,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint,
  primary key (user_id, id)
);

create table if not exists public.user_assistant_messages (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  role text not null default '',
  text text not null default '',
  source text not null default '',
  timestamp_ms bigint not null default (extract(epoch from now()) * 1000)::bigint,
  deleted boolean not null default false,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint,
  primary key (user_id, id)
);

alter table public.user_cattle enable row level security;
alter table public.user_alerts enable row level security;
alter table public.user_cow_records enable row level security;
alter table public.user_health_logs enable row level security;
alter table public.user_assistant_messages enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='user_cattle' and policyname='user_cattle_rw_own'
  ) then
    create policy user_cattle_rw_own on public.user_cattle
      for all
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='user_alerts' and policyname='user_alerts_rw_own'
  ) then
    create policy user_alerts_rw_own on public.user_alerts
      for all
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='user_cow_records' and policyname='user_cow_records_rw_own'
  ) then
    create policy user_cow_records_rw_own on public.user_cow_records
      for all
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='user_health_logs' and policyname='user_health_logs_rw_own'
  ) then
    create policy user_health_logs_rw_own on public.user_health_logs
      for all
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='user_assistant_messages' and policyname='user_assistant_messages_rw_own'
  ) then
    create policy user_assistant_messages_rw_own on public.user_assistant_messages
      for all
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;
