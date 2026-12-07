-- =====================================================================
-- 002 · 인생 컨텐츠 · 어린 시절 사진 · 수정 링크 (schema.sql 다음에 실행)
--   mt_rsvp 에 life(최대 3개) · photo(저장소 경로) · edit_token(수정 링크) 추가
--   mt_submit  : 새 인자 p_life, p_photo, p_token · {status, token} 반환
--   mt_load    : 수정 링크(token)로 내 답 불러오기
--   mt_life    : 슬라이드용 인생 컨텐츠 목록
--   mt_photos  : 슬라이드용 어린 시절 사진 목록
--   저장소 mt-photos : 공개 읽기(무작위 파일명), 업로드만 허용, 목록 조회 불가
-- =====================================================================
alter table public.mt_rsvp
  add column if not exists life       jsonb not null default '[]'::jsonb,
  add column if not exists photo      text,
  add column if not exists edit_token uuid not null default gen_random_uuid();
create unique index if not exists mt_rsvp_edit_token_idx on public.mt_rsvp (edit_token);

drop function if exists public.mt_submit(text, boolean, text, jsonb, jsonb);

create or replace function public.mt_submit(
  p_name      text,
  p_gift_ok   boolean,
  p_gift_hint text  default null,
  p_ox        jsonb default '{}'::jsonb,
  p_votes     jsonb default '{}'::jsonb,
  p_life      jsonb default '[]'::jsonb,
  p_photo     text  default null,      -- null = 그대로, '' = 삭제, 경로 = 교체
  p_token     uuid  default null       -- 수정 링크로 들어온 경우
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_key    text := public.mt_name_key(p_name);
  v_votes  jsonb := '{}'::jsonb;
  v_life   jsonb := '[]'::jsonb;
  v_id     uuid;
  v_other  uuid;
  v_token  uuid;
  v_status text;
  r        record;
begin
  if char_length(v_key) < 2 or char_length(trim(p_name)) > 20 then
    raise exception '이름을 성 포함 2~20자로 입력해 주세요.';
  end if;
  if coalesce(p_gift_ok, false) is not true then
    raise exception '선물 준비(2만원 미만)에 체크해 주세요.';
  end if;

  if jsonb_typeof(coalesce(p_ox, '{}'::jsonb)) <> 'object' then raise exception 'O/X 답 형식이 잘못됐어요.'; end if;
  for r in select * from jsonb_each(coalesce(p_ox, '{}'::jsonb)) loop
    if r.key !~ '^q[0-9]{1,2}$' or jsonb_typeof(r.value) <> 'boolean' then raise exception 'O/X 답 형식이 잘못됐어요.'; end if;
  end loop;

  if jsonb_typeof(coalesce(p_votes, '{}'::jsonb)) <> 'object' then raise exception '투표 형식이 잘못됐어요.'; end if;
  for r in select * from jsonb_each_text(coalesce(p_votes, '{}'::jsonb)) loop
    if r.key !~ '^v[0-9]{1,2}$' or char_length(r.value) > 20 then raise exception '투표는 이름(20자 이내)으로 적어 주세요.'; end if;
    if trim(r.value) <> '' then v_votes := v_votes || jsonb_build_object(r.key, trim(r.value)); end if;
  end loop;

  if jsonb_typeof(coalesce(p_life, '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_life, '[]'::jsonb)) > 3 then
    raise exception '인생 컨텐츠는 3개까지 적어 주세요.';
  end if;
  for r in select value from jsonb_array_elements_text(coalesce(p_life, '[]'::jsonb)) as t(value) loop
    if char_length(r.value) > 60 then raise exception '인생 컨텐츠는 하나당 60자 이내로 적어 주세요.'; end if;
    if trim(r.value) <> '' then v_life := v_life || to_jsonb(trim(r.value)); end if;
  end loop;

  if p_photo is not null and p_photo <> '' and p_photo !~ '^[0-9a-f-]{36}\.(jpg|png|webp)$' then
    raise exception '사진 형식이 잘못됐어요.';
  end if;

  -- 어느 행을 고칠지: 수정 링크 > 같은 이름
  if p_token is not null then select id into v_id from public.mt_rsvp where edit_token = p_token; end if;
  select id into v_other from public.mt_rsvp where name_key = v_key;
  if v_id is not null and v_other is not null and v_other <> v_id then
    raise exception '이미 다른 사람이 같은 이름으로 냈어요. 성을 포함한 이름인지 확인해 주세요.';
  end if;
  v_id := coalesce(v_id, v_other);

  if v_id is null then
    insert into public.mt_rsvp (name, name_key, gift_ok, gift_hint, ox, votes, life, photo)
    values (trim(p_name), v_key, true, nullif(trim(p_gift_hint), ''), coalesce(p_ox, '{}'::jsonb), v_votes, v_life, nullif(p_photo, ''))
    returning edit_token into v_token;
    v_status := 'created';
  else
    update public.mt_rsvp set
      name = trim(p_name), name_key = v_key, gift_ok = true,
      gift_hint = nullif(trim(p_gift_hint), ''), ox = coalesce(p_ox, '{}'::jsonb), votes = v_votes, life = v_life,
      photo = case when p_photo is null then photo else nullif(p_photo, '') end,
      updated_at = now()
    where id = v_id
    returning edit_token into v_token;
    v_status := 'updated';
  end if;

  return json_build_object('status', v_status, 'token', v_token);
end;
$$;

create or replace function public.mt_load(p_token uuid)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('name', name, 'gift_hint', gift_hint, 'ox', ox, 'votes', votes, 'life', life, 'photo', photo)
    from public.mt_rsvp where edit_token = p_token
$$;
create or replace function public.mt_life()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('name', name, 'items', life) order by created_at), '[]'::json)
    from public.mt_rsvp where jsonb_array_length(life) > 0
$$;
create or replace function public.mt_photos()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('name', name, 'path', photo) order by created_at), '[]'::json)
    from public.mt_rsvp where photo is not null
$$;

revoke all on function public.mt_submit(text, boolean, text, jsonb, jsonb, jsonb, text, uuid) from public;
revoke all on function public.mt_load(uuid) from public;
revoke all on function public.mt_life() from public;
revoke all on function public.mt_photos() from public;
grant execute on function public.mt_submit(text, boolean, text, jsonb, jsonb, jsonb, text, uuid) to anon, authenticated;
grant execute on function public.mt_load(uuid) to anon, authenticated;
grant execute on function public.mt_life() to anon, authenticated;
grant execute on function public.mt_photos() to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mt-photos', 'mt-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "mt photos upload" on storage.objects;
create policy "mt photos upload" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'mt-photos' and name ~ '^[0-9a-f-]{36}\.(jpg|png|webp)$');
