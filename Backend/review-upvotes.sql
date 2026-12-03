-- Compatibility entry point: identical migration to review-helpful.sql. Run either file, not both.
-- Helpful / Полезно for app-authored reviews only (not Google reviews).
-- Run this entire file AFTER setup.sql and restaurant-community.sql.
-- Safe to rerun; existing reviews and votes are preserved. No live SQL is run by the app.
begin;

create table if not exists public.toilet_review_helpful (
  review_id uuid not null references public.reviews(id) on delete cascade on update cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  primary key (review_id, user_id)
);
create table if not exists public.restaurant_review_helpful (
  review_id uuid not null references public.restaurant_reviews(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  primary key (review_id, user_id)
);
create index if not exists toilet_review_helpful_user_idx on public.toilet_review_helpful(user_id);
create index if not exists restaurant_review_helpful_user_idx on public.restaurant_review_helpful(user_id);
alter table public.toilet_review_helpful enable row level security;
alter table public.restaurant_review_helpful enable row level security;
-- No direct access or client-supplied voter identity. Only bounded RPCs below.
revoke all on public.toilet_review_helpful, public.restaurant_review_helpful from public, anon, authenticated;

create or replace function public.review_helpful_status(p_kind text, p_review_ids uuid[])
returns table(review_id uuid, review_kind text, helpful_count bigint, has_voted boolean)
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_kind is null or p_kind not in ('toilet','restaurant') then
    raise exception 'Unknown review kind' using errcode = '22023';
  end if;
  if p_review_ids is null or cardinality(p_review_ids) > 100 or array_position(p_review_ids, null) is not null then
    raise exception 'Expected up to 100 review IDs' using errcode = '22023';
  end if;
  if p_kind = 'toilet' then
    return query select r.id, p_kind, count(v.user_id), coalesce(bool_or(v.user_id = auth.uid()), false)
      from public.reviews r left join public.toilet_review_helpful v on v.review_id = r.id
      where r.id = any(p_review_ids) group by r.id order by r.id;
  else
    return query select r.id, p_kind, count(v.user_id), coalesce(bool_or(v.user_id = auth.uid()), false)
      from public.restaurant_reviews r left join public.restaurant_review_helpful v on v.review_id = r.id
      where r.id = any(p_review_ids) group by r.id order by r.id;
  end if;
end;
$$;
revoke all on function public.review_helpful_status(text,uuid[]) from public, anon, authenticated;
grant execute on function public.review_helpful_status(text,uuid[]) to anon, authenticated;

create or replace function public.set_review_helpful(p_kind text, p_review_id uuid, p_helpful boolean)
returns table(review_id uuid, review_kind text, helpful_count bigint, has_voted boolean)
language plpgsql security definer set search_path = '' as $$
declare voter uuid := auth.uid(); author uuid;
begin
  if voter is null then raise exception 'Sign in to vote' using errcode = '42501'; end if;
  if p_kind is null or p_kind not in ('toilet','restaurant') or p_review_id is null or p_helpful is null then
    raise exception 'Invalid helpful vote' using errcode = '22023';
  end if;
  -- Serialize all changes for a review, including concurrent retries on two phones.
  -- The PK is an additional uniqueness guarantee; the parent lock also coordinates deletion.
  if p_kind = 'toilet' then
    select r.author_id into author from public.reviews r where r.id = p_review_id for update;
  else
    select r.author_id into author from public.restaurant_reviews r where r.id = p_review_id for update;
  end if;
  if author is null then raise exception 'Review no longer exists' using errcode = 'P0002'; end if;
  if author = voter then raise exception 'Cannot vote for your own review' using errcode = '42501'; end if;
  if p_kind = 'toilet' then
    if p_helpful then
      insert into public.toilet_review_helpful values(p_review_id, voter) on conflict do nothing;
    else
      delete from public.toilet_review_helpful v where v.review_id = p_review_id and v.user_id = voter;
    end if;
  else
    if p_helpful then
      insert into public.restaurant_review_helpful values(p_review_id, voter) on conflict do nothing;
    else
      delete from public.restaurant_review_helpful v where v.review_id = p_review_id and v.user_id = voter;
    end if;
  end if;
  return query select * from public.review_helpful_status(p_kind, array[p_review_id]);
end;
$$;
revoke all on function public.set_review_helpful(text,uuid,boolean) from public, anon, authenticated;
grant execute on function public.set_review_helpful(text,uuid,boolean) to authenticated;
notify pgrst, 'reload schema';
commit;
