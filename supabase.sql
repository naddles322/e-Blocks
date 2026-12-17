create table if not exists public.eb_records (
  collection text not null,
  id text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (collection, id)
);

create index if not exists eb_records_collection_idx
  on public.eb_records (collection);

alter table public.eb_records enable row level security;

grant select on public.eb_records to anon, authenticated;
grant insert, update, delete on public.eb_records to authenticated;

drop policy if exists eb_records_read on public.eb_records;
create policy eb_records_read on public.eb_records
  for select using (
    collection in ('games', 'profiles', 'shop', 'rooms')
    or (collection in ('offers', 'answers') and auth.uid() is not null)
  );

drop policy if exists eb_records_insert on public.eb_records;
create policy eb_records_insert on public.eb_records
  for insert to authenticated with check (
    (collection = 'profiles' and id = auth.uid()::text)
    or (collection = 'games' and data ->> 'by' = auth.uid()::text)
    or (collection = 'rooms' and data ->> 'owner' = auth.uid()::text)
    or (collection = 'offers' and data ->> 'by' = auth.uid()::text)
    or (collection = 'answers' and data ->> 'owner' = auth.uid()::text)
    or (collection = 'shop' and data ->> 'by' = auth.uid()::text)
    or (collection = 'reports' and data ->> 'by' = auth.uid()::text)
  );

drop policy if exists eb_records_update_owned on public.eb_records;
create policy eb_records_update_owned on public.eb_records
  for update to authenticated using (
    (collection = 'profiles' and id = auth.uid()::text)
    or (collection = 'games' and data ->> 'by' = auth.uid()::text)
    or (collection = 'rooms' and data ->> 'owner' = auth.uid()::text)
    or (collection = 'shop' and data ->> 'by' = auth.uid()::text)
  ) with check (
    (collection = 'profiles' and id = auth.uid()::text)
    or (collection = 'games' and data ->> 'by' = auth.uid()::text)
    or (collection = 'rooms' and data ->> 'owner' = auth.uid()::text)
    or (collection = 'shop' and data ->> 'by' = auth.uid()::text)
  );

drop policy if exists eb_records_delete_owned on public.eb_records;
create policy eb_records_delete_owned on public.eb_records
  for delete to authenticated using (
    (collection = 'profiles' and id = auth.uid()::text)
    or (collection = 'games' and data ->> 'by' = auth.uid()::text)
    or (collection = 'rooms' and data ->> 'owner' = auth.uid()::text)
    or (collection = 'shop' and data ->> 'by' = auth.uid()::text)
  );

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'eb_records'
  ) then
    alter publication supabase_realtime add table public.eb_records;
  end if;
end
$$;
