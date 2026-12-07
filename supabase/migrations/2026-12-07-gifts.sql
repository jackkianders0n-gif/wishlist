-- Gifts: presents Jack is buying (for Mum and Jakey). Run once in the SQL Editor. Safe to re-run.
--
-- Private: every row belongs to the person who made it (owner), and the rule below only lets
-- the owner see or change it. Jakey can't see these rows, even though he's a member.
-- Nothing here is reachable from share links.

-- Who you're buying for, and the budget for each.
create table if not exists public.wl_gift_people (
  id         uuid primary key default gen_random_uuid(),
  owner      uuid not null default auth.uid() references public.wl_members(user_id) on delete cascade,
  name       text not null check (length(name) between 1 and 40),
  budget     numeric(10,2) check (budget is null or budget >= 0),
  sort       int  not null default 0,
  created_at timestamptz not null default now(),
  unique (owner, name)
);

-- One row per present.
create table if not exists public.wl_gifts (
  id               uuid primary key default gen_random_uuid(),
  owner            uuid not null default auth.uid() references public.wl_members(user_id) on delete cascade,
  person_id        uuid not null references public.wl_gift_people(id) on delete cascade,
  title            text not null check (length(title) between 1 and 200),
  status           text not null default 'idea' check (status in ('idea', 'ordered', 'arrived', 'wrapped')),
  -- The shop link (optional): same fields as wl_options.
  url              text check (url is null or url ~* '^https?://'),
  store            text,
  product_title    text,
  image            text check (image is null or image ~* '^https?://'),
  price            numeric(10,2),
  previous_price   numeric(10,2),
  size             text check (size is null or length(size) between 1 and 30),
  price_checked_at timestamptz,
  auto_fetch       boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index if not exists wl_gifts_person_idx on public.wl_gifts(person_id);

drop trigger if exists wl_gifts_touch on public.wl_gifts;
create trigger wl_gifts_touch before update on public.wl_gifts for each row execute function public.wl_touch();

-- Owner only.
alter table public.wl_gift_people enable row level security;
alter table public.wl_gifts       enable row level security;

drop policy if exists "owner only" on public.wl_gift_people;
create policy "owner only" on public.wl_gift_people
  for all to authenticated
  using (owner = auth.uid() and public.wl_is_member())
  with check (owner = auth.uid() and public.wl_is_member());

drop policy if exists "owner only" on public.wl_gifts;
create policy "owner only" on public.wl_gifts
  for all to authenticated
  using (owner = auth.uid() and public.wl_is_member())
  with check (
    owner = auth.uid() and public.wl_is_member()
    and exists (select 1 from public.wl_gift_people p where p.id = person_id and p.owner = auth.uid())
  );

-- Live updates between your own phone and laptop (the owner rule still applies).
do $$ begin
  alter publication supabase_realtime add table public.wl_gifts;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.wl_gift_people;
exception when duplicate_object then null; end $$;
