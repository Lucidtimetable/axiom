-- AXIOM V2 — exécuter dans SQL Editor de votre projet Supabase.
-- Données privées par utilisateur. Les suppressions sont des tombstones.
create table if not exists public.axiom_records (
  owner uuid not null references auth.users(id) on delete cascade,
  id text not null check (length(id) between 1 and 200),
  payload jsonb,
  deleted boolean not null default false,
  version text not null check (length(version) between 1 and 200),
  updated_at timestamptz not null default now(),
  primary key (owner,id),
  check ((deleted and payload is null) or (not deleted and payload is not null)),
  check (payload is null or octet_length(payload::text) < 30000)
);
alter table public.axiom_records enable row level security;
revoke all on public.axiom_records from anon, authenticated;
grant select, insert, update on public.axiom_records to authenticated;
drop policy if exists axiom_read on public.axiom_records;
create policy axiom_read on public.axiom_records for select to authenticated using ((select auth.uid()) = owner);
drop policy if exists axiom_insert on public.axiom_records;
create policy axiom_insert on public.axiom_records for insert to authenticated with check ((select auth.uid()) = owner);
drop policy if exists axiom_update on public.axiom_records;
create policy axiom_update on public.axiom_records for update to authenticated using ((select auth.uid()) = owner) with check ((select auth.uid()) = owner);

-- Synchronisation atomique par compte : seules les versions explicitement modifiées sont écrites.
-- Une opération répétée après une coupure réseau est idempotente.
create or replace function public.axiom_sync(changes jsonb default '[]'::jsonb)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  u uuid := auth.uid(); c jsonb; r public.axiom_records%rowtype;
  rid text; op text; base text; gone boolean; body jsonb;
  accepted jsonb := '[]'::jsonb; conflicts jsonb := '[]'::jsonb; snapshot jsonb;
begin
  if u is null then raise exception 'Authentication required'; end if;
  if jsonb_typeof(changes) is distinct from 'array' or jsonb_array_length(changes)>200 then raise exception 'Invalid batch'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,0));
  for c in select value from jsonb_array_elements(changes) loop
    rid := c->>'id'; op := c->>'op'; base := c->>'base'; gone := coalesce((c->>'deleted')::boolean,false); body := case when gone then null else c->'payload' end;
    if rid is null or op is null or length(rid) not between 1 and 200 or length(op) not between 1 and 200 then raise exception 'Invalid record'; end if;
    select * into r from public.axiom_records where owner=u and id=rid;
    if found and r.version=op then
      accepted := accepted || jsonb_build_array(jsonb_build_object('id',rid,'version',op));
    elsif r.version is not distinct from base then
      insert into public.axiom_records(owner,id,payload,deleted,version,updated_at) values(u,rid,body,gone,op,now())
      on conflict (owner,id) do update set payload=excluded.payload,deleted=excluded.deleted,version=excluded.version,updated_at=now();
      accepted := accepted || jsonb_build_array(jsonb_build_object('id',rid,'version',op));
    else
      conflicts := conflicts || jsonb_build_array(jsonb_build_object('id',rid,'version',r.version));
    end if;
  end loop;
  select coalesce(jsonb_agg(jsonb_build_object('id',id,'payload',payload,'deleted',deleted,'version',version,'updated_at',updated_at) order by id),'[]'::jsonb) into snapshot from public.axiom_records where owner=u;
  return jsonb_build_object('accepted',accepted,'conflicts',conflicts,'records',snapshot,'server_time',now());
end;
$$;
revoke all on function public.axiom_sync(jsonb) from public, anon;
grant execute on function public.axiom_sync(jsonb) to authenticated;
