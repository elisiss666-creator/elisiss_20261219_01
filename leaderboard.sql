create schema if not exists energy_private;
create table energy_private.scores (
 classroom text not null check (classroom ~ '^[一二三四五六七八九十年級班甲乙丙丁戊己庚辛壬癸0-9A-Za-z]{1,8}$'),
 alias_name text not null check (alias_name ~ '^[一-龥A-Za-z0-9]{1,10}$'),
 ms bigint not null check(ms between 15000 and 604800000),
 achieved timestamptz not null default clock_timestamp(),
 primary key(classroom,alias_name)
);
alter table energy_private.scores enable row level security;
revoke all on energy_private.scores from public, anon, authenticated;
create function public.energy_top() returns table ("group" text,name text,elapsed bigint)
language sql stable security definer set search_path='' as $$
 select classroom,alias_name,ms from energy_private.scores order by ms,achieved,classroom,alias_name limit 20
$$;
create function public.energy_submit(room text,nick text,duration bigint) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform pg_advisory_xact_lock(2026121901);
 insert into energy_private.scores as t values(room,nick,duration,clock_timestamp())
 on conflict(classroom,alias_name) do update set ms=excluded.ms,achieved=excluded.achieved where excluded.ms<t.ms;
 delete from energy_private.scores where (classroom,alias_name) in
 (select classroom,alias_name from energy_private.scores order by ms,achieved,classroom,alias_name offset 20);
end $$;
revoke all on function public.energy_top(),public.energy_submit(text,text,bigint) from public;
grant execute on function public.energy_top(),public.energy_submit(text,text,bigint) to anon;
