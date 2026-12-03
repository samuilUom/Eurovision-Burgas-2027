-- Optional shared category details for Eurovision Burgas 2027.
-- Run the whole file in your existing Supabase SQL Editor.
-- Adds one nullable column. Keeps existing rows, RLS policies and admin roles.
begin;

alter table public.city_places add column if not exists features jsonb;

create or replace function public.valid_city_place_features(value jsonb, place_category text)
returns boolean language plpgsql immutable set search_path = pg_catalog as $$
declare
  allowed text[];
  field record;
  text_value text;
begin
  if value is null then return true; end if;
  if jsonb_typeof(value) <> 'object' or octet_length(value::text) > 10000 then return false; end if;
  allowed := case place_category
    when 'restaurants' then array['phone','menu','booking','cuisine','price','dietary','seating','access']
    when 'atms' then array['bank','services','currencies','access']
    when 'shopping' then array['phone','shopType','payment','facilities','access']
    when 'hospitals' then array['phone','services','languages','access']
    when 'pharmacies' then array['phone','services','languages','access']
    when 'fuel' then array['phone','fuels','facilities','payment','access']
    when 'charging' then array['operatorName','connectors','power','payment','parking','access']
    when 'transport' then array['routes','access','facilities']
    else array[]::text[] end;
  for field in select * from jsonb_each(value) loop
    if not (field.key = any(allowed)) or jsonb_typeof(field.value) <> 'string' then return false; end if;
    text_value := field.value #>> '{}';
    if char_length(btrim(text_value)) = 0 then return false; end if;
    if field.key in ('menu','booking') then
      if char_length(text_value) > 1024 or text_value !~* '^https?://[^/[:space:]]+[^[:space:]]*$' then return false; end if;
    elsif char_length(text_value) > 200 then return false;
    end if;
  end loop;
  return true;
end;
$$;

revoke all on function public.valid_city_place_features(jsonb,text) from public;
grant execute on function public.valid_city_place_features(jsonb,text) to anon, authenticated, service_role;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'city_place_features_valid'
                 and conrelid = 'public.city_places'::regclass) then
    alter table public.city_places add constraint city_place_features_valid
      check (public.valid_city_place_features(features, category));
  end if;
end;
$$;

grant insert(features), update(features) on public.city_places to authenticated;
notify pgrst, 'reload schema';
commit;
select 'Place details ready' as result;
