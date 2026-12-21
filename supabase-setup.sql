-- V-CONTROL BOS v6.2 — Supabase Multi-Device Sync Schema & RLS
-- Paste and run this once in your Supabase SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.boardroom_state (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  version text not null default 'bos-v6.2',
  ring_fenced boolean not null default true,
  state_json jsonb not null,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (owner_id)
);

create table if not exists public.boardroom_snapshots (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  snapshot_date date not null,
  audit_net_worth numeric(16, 2) not null,
  total_debt numeric(16, 2) not null,
  cc_od_cushion numeric(16, 2) not null default 0,
  verdict text not null,
  payload_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (owner_id, snapshot_date)
);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_boardroom_state_updated_at on public.boardroom_state;
create trigger trg_boardroom_state_updated_at
before update on public.boardroom_state
for each row execute function public.set_updated_at();

alter table public.boardroom_state enable row level security;
alter table public.boardroom_snapshots enable row level security;

drop policy if exists "owner_select_state" on public.boardroom_state;
create policy "owner_select_state" on public.boardroom_state
  for select using (auth.uid() = owner_id);

drop policy if exists "owner_insert_state" on public.boardroom_state;
create policy "owner_insert_state" on public.boardroom_state
  for insert with check (auth.uid() = owner_id);

drop policy if exists "owner_update_state" on public.boardroom_state;
create policy "owner_update_state" on public.boardroom_state
  for update using (auth.uid() = owner_id) with check (auth.uid() = owner_id);

drop policy if exists "owner_select_snapshots" on public.boardroom_snapshots;
create policy "owner_select_snapshots" on public.boardroom_snapshots
  for select using (auth.uid() = owner_id);

drop policy if exists "owner_insert_snapshots" on public.boardroom_snapshots;
create policy "owner_insert_snapshots" on public.boardroom_snapshots
  for insert with check (auth.uid() = owner_id);

drop policy if exists "owner_delete_snapshots" on public.boardroom_snapshots;
create policy "owner_delete_snapshots" on public.boardroom_snapshots
  for delete using (auth.uid() = owner_id);
