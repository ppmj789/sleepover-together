-- =====================================================================
-- 005 · 2026 올해의 자랑 ("이 자랑은 누구?" 퀴즈) — 004 다음에 실행
-- =====================================================================
alter table public.mt_rsvp add column if not exists brag text check (char_length(brag) <= 80);

drop function if exists public.mt_submit(text, boolean, text, jsonb, jsonb, jsonb, text, uuid, text, text);

create or replace function public.mt_submit(
  p_name      text,
  p_gift_ok   boolean,
  p_gift_hint text  default null,
  p_ox        jsonb default '{}'::jsonb,
  p_votes     jsonb default '{}'::jsonb,
  p_life      jsonb default '[]'::jsonb,
  p_photo     text  default null,      -- null = 그대로, '' = 삭제, 경로 = 교체
  p_token     uuid  default null,      -- 수정 링크로 들어온 경우
  p_bucket    text  default null,      -- 2027 버킷리스트
  p_lock      text  default null,      -- 잠금화면 캡처 (null = 그대로, '' = 삭제, 경로 = 교체)
  p_brag      text  default null       -- 2026 올해의 자랑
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

  if jsonb_typeof(coalesce(p_life, '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_life, '[]'::jsonb)) > 1 then
    raise exception '인생 컨텐츠는 하나만 적어 주세요.';
  end if;
  for r in select value from jsonb_array_elements_text(coalesce(p_life, '[]'::jsonb)) as t(value) loop
    if char_length(r.value) > 60 then raise exception '인생 컨텐츠는 하나당 60자 이내로 적어 주세요.'; end if;
    if trim(r.value) <> '' then v_life := v_life || to_jsonb(trim(r.value)); end if;
  end loop;

  if char_length(trim(coalesce(p_bucket, ''))) < 2 then
    raise exception '2027 버킷리스트를 하나 적어 주세요.';
  end if;
  if char_length(trim(p_bucket)) > 80 then
    raise exception '버킷리스트는 80자 이내로 적어 주세요.';
  end if;

  if char_length(trim(coalesce(p_brag, ''))) < 2 then
    raise exception '2026 올해의 자랑을 하나 적어 주세요.';
  end if;
  if char_length(trim(p_brag)) > 80 then
    raise exception '올해의 자랑은 80자 이내로 적어 주세요.';
  end if;

  if p_photo is not null and p_photo <> '' and p_photo !~ '^[0-9a-f-]{36}\.(jpg|png|webp)$' then
    raise exception '사진 형식이 잘못됐어요.';
  end if;

  if p_lock is not null and p_lock <> '' and p_lock !~ '^[0-9a-f-]{36}\.(jpg|png|webp)$' then
    raise exception '잠금화면 사진 형식이 잘못됐어요.';
  end if;

  -- 어느 행을 고칠지: 수정 링크 > 같은 이름
  if p_token is not null then select id into v_id from public.mt_rsvp where edit_token = p_token; end if;
  select id into v_other from public.mt_rsvp where name_key = v_key;
  if v_id is not null and v_other is not null and v_other <> v_id then
    raise exception '이미 다른 사람이 같은 이름으로 냈어요. 성을 포함한 이름인지 확인해 주세요.';
  end if;
  v_id := coalesce(v_id, v_other);

  if v_id is null then
    insert into public.mt_rsvp (name, name_key, gift_ok, gift_hint, ox, votes, life, photo, bucket, lockscreen, brag)
    values (trim(p_name), v_key, true, nullif(trim(p_gift_hint), ''), coalesce(p_ox, '{}'::jsonb), v_votes, v_life, nullif(p_photo, ''), trim(p_bucket), nullif(p_lock, ''), trim(p_brag))
    returning edit_token into v_token;
    v_status := 'created';
  else
    update public.mt_rsvp set
      name = trim(p_name), name_key = v_key, gift_ok = true,
      gift_hint = nullif(trim(p_gift_hint), ''), ox = coalesce(p_ox, '{}'::jsonb), votes = v_votes, life = v_life,
      photo = case when p_photo is null then photo else nullif(p_photo, '') end,
      bucket = trim(p_bucket),
      brag = trim(p_brag),
      lockscreen = case when p_lock is null then lockscreen else nullif(p_lock, '') end,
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
  select json_build_object('name', name, 'gift_hint', gift_hint, 'ox', ox, 'votes', votes, 'life', life,
                           'photo', photo, 'bucket', bucket, 'lockscreen', lockscreen, 'brag', brag)
    from public.mt_rsvp where edit_token = p_token
$$;

create or replace function public.mt_brags()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('name', name, 'brag', brag) order by created_at), '[]'::json)
    from public.mt_rsvp where coalesce(brag, '') <> ''
$$;

revoke all on function public.mt_submit(text, boolean, text, jsonb, jsonb, jsonb, text, uuid, text, text, text) from public;
revoke all on function public.mt_brags() from public;
grant execute on function public.mt_submit(text, boolean, text, jsonb, jsonb, jsonb, text, uuid, text, text, text) to anon, authenticated;
grant execute on function public.mt_brags() to anon, authenticated;
