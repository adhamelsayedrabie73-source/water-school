-- =====================================================================
--  منصة المدرسة الثانوية لمياه الشرب والصرف الصحي بالإسكندرية
--  إعداد قاعدة بيانات Supabase  (الصق هذا الملف كاملاً في SQL Editor ثم Run)
--  آمن لإعادة التشغيل أكثر من مرة.
-- =====================================================================

-- ★★★ غيّر هذا الكود قبل التشغيل: كود صاحب المنصة السري ★★★
-- (يمكنك تغييره لاحقاً بتشغيل:  update ws_config set value='الكود الجديد' where key='owner_code';)
create table if not exists ws_config (key text primary key, value text not null);
insert into ws_config(key,value) values ('owner_code','qwsxc47') on conflict (key) do nothing;

create table if not exists ws_students (
  id serial primary key,
  name text not null,
  code text not null
);
create table if not exists ws_sessions (
  token uuid primary key default gen_random_uuid(),
  uid text not null, username text not null, role text not null,
  created timestamptz not null default now()
);
create table if not exists ws_docs (
  col text not null, id text not null, data jsonb not null,
  primary key (col, id)
);
create table if not exists ws_revs (col text primary key, rev bigint not null default 0);
create table if not exists ws_tickets (
  ticket text primary key, kind text not null, uid text not null,
  created timestamptz not null default now()
);
create table if not exists ws_attempts (k text primary key, n int not null default 0, first_at timestamptz not null default now());
create table if not exists ws_banned (word text primary key);

-- إغلاق الجداول بالكامل أمام المتصفح: الوصول فقط عبر الدوال بالأسفل
alter table ws_config enable row level security;
alter table ws_students enable row level security;
alter table ws_sessions enable row level security;
alter table ws_docs enable row level security;
alter table ws_revs enable row level security;
alter table ws_tickets enable row level security;
alter table ws_attempts enable row level security;
alter table ws_banned enable row level security;
revoke all on ws_config, ws_students, ws_sessions, ws_docs, ws_revs, ws_tickets, ws_attempts, ws_banned from anon, authenticated;

-- ---------- الكلمات الممنوعة الأساسية ----------
insert into ws_banned(word) values
  ('غبي'),
  ('أهبل'),
  ('أحمق'),
  ('حمار'),
  ('كلب'),
  ('حيوان'),
  ('زبالة'),
  ('حقير'),
  ('واطي'),
  ('قليل الأدب'),
  ('عديم الشرف'),
  ('عديم الأخلاق'),
  ('فاشل'),
  ('تافه'),
  ('سخيف'),
  ('متخلف'),
  ('يا وسخ'),
  ('يا قذر'),
  ('يا نجس'),
  ('يا منحط'),
  ('ابن الكلب'),
  ('ابن الحمار'),
  ('ابن الوسخة'),
  ('يا خاين'),
  ('يا كذاب'),
  ('يا نصاب'),
  ('عرص'),
  ('شرموط'),
  ('شرموطة'),
  ('قحبة'),
  ('عاهرة'),
  ('زانية'),
  ('خول'),
  ('معرص'),
  ('متناك'),
  ('ابن المتناكة'),
  ('كس'),
  ('زب'),
  ('طيز'),
  ('خرا'),
  ('نيك'),
  ('ينيك'),
  ('منيوك'),
  ('منيك'),
  ('لبوة'),
  ('هقتلك'),
  ('هموتك'),
  ('هدبحك'),
  ('هكسرك'),
  ('هضربك'),
  ('هأذيك'),
  ('هانتقم منك'),
  ('هجيبك'),
  ('مش هسيبك'),
  ('هخليك تندم'),
  ('fuck'),
  ('fucking'),
  ('shit'),
  ('bitch'),
  ('asshole'),
  ('bastard'),
  ('motherfucker'),
  ('dick'),
  ('pussy'),
  ('slut'),
  ('whore'),
  ('dumbass'),
  ('idiot'),
  ('son of a bitch'),
  ('احا'),
  ('كس امك'),
  ('كسمك')
on conflict do nothing;

-- ---------- كشف الطلاب (الاسم الكامل + الكود) ----------
delete from ws_students;
insert into ws_students(name, code) values
  ('أدهم السيد ربيع', 'qwert8uiop3asd'),
  ('اسامه ايمن', '200413'),
  ('احمد رجب', '101384'),
  ('بلال عبد الواحد', '312867'),
  ('احمد حسن', '164176'),
  ('انس', '586327'),
  ('احمد تامر', '877317'),
  ('احمد وائل محمد صلاح', '176162'),
  ('احمد الدسوقي', '811968'),
  ('محمد هاني', '220079'),
  ('احمد رمضان', '726179'),
  ('حسن احمد فؤاد', '202002'),
  ('بدوي ابراهيم', '836345'),
  ('احمد محمد سلامه', '105633'),
  ('ايساف محمد', '315647'),
  ('إسلام اسامه', '431231'),
  ('أدهم محمد فرج', '326486'),
  ('ابراهيم عبد الحميد', '401091'),
  ('احمد الشريف', '374613'),
  ('ابراهيم الداغر', '664639'),
  ('أحمد وائل عبد الرسول', '757934'),
  ('احمد محمد احمد المرسي', '899369');

-- ---------- أدوات مساعدة ----------
create or replace function ws_now_ms() returns bigint language sql stable as
$$ select (extract(epoch from clock_timestamp())*1000)::bigint $$;

create or replace function ws_nrm(t text) returns text language sql immutable as $$
  select regexp_replace(
    translate(lower(coalesce(t,'')), 'أإآٱىةؤئکی', 'اااايهويكي'),
    E'[ً-ٰـ\\s]+', '', 'g')
$$;

create or replace function ws_tokens(t text) returns text[] language plpgsql immutable as $$
declare s text; w text; res text[] := '{}';
begin
  s := lower(coalesce(t,''));
  s := regexp_replace(s, E'[ً-ٰـ]', '', 'g');
  s := translate(s, 'أإآٱىةؤئکی', 'اااايهويكي');
  s := translate(s, '@$', 'as');
  s := regexp_replace(s, E'[^a-z0-9ء-ي]+', ' ', 'g');
  s := btrim(s);
  if s = '' then return res; end if;
  foreach w in array regexp_split_to_array(s, ' +') loop
    if w ~ '[a-z]' then w := translate(w, '01345', 'oieas'); end if;
    w := regexp_replace(w, '(.)\1+', '\1', 'g');
    res := res || w;
  end loop;
  return res;
end $$;

create or replace function ws_is_bad(t text) returns boolean language plpgsql stable as $$
declare tk text[]; bw text; bt text[]; i int; j int; ok boolean; v text[]; k int; custom jsonb;
begin
  tk := ws_tokens(t);
  if coalesce(array_length(tk,1),0) = 0 then return false; end if;
  select data->'words' into custom from ws_docs where col='settings' and id='banned';
  for bw in
    select word from ws_banned
    union all
    select jsonb_array_elements_text(case when jsonb_typeof(custom)='array' then custom else '[]'::jsonb end)
  loop
    bt := ws_tokens(bw);
    if coalesce(array_length(bt,1),0) = 0 then continue; end if;
    if array_length(bt,1) = 1 then
      for i in 1..array_length(tk,1) loop
        v := array[tk[i]];
        if length(tk[i]) > 3 then
          v := v || regexp_replace(tk[i], '^[وفبلك]', '') || regexp_replace(tk[i], '^[وفبلك]?ال', '') || regexp_replace(tk[i], '^ي(?=.{3,})', '');
        end if;
        for k in 1..array_length(v,1) loop
          if v[k] = bt[1] and (k = 1 or length(v[k]) >= 3) then return true; end if;
        end loop;
      end loop;
    else
      for i in 1..(array_length(tk,1) - array_length(bt,1) + 1) loop
        ok := true;
        for j in 1..array_length(bt,1) loop
          if tk[i+j-1] <> bt[j] then ok := false; exit; end if;
        end loop;
        if ok then return true; end if;
      end loop;
    end if;
  end loop;
  return false;
end $$;

-- التحقق من الجلسة (داخلي)
create or replace function ws_auth(p_token text, out o_uid text, out o_user text, out o_role text)
language plpgsql security definer set search_path = public as $$
declare tk uuid;
begin
  begin tk := p_token::uuid; exception when others then raise exception 'unauthorized'; end;
  select uid, username, role into o_uid, o_user, o_role from ws_sessions
    where token = tk and created > now() - interval '30 days';
  if o_uid is null then raise exception 'unauthorized'; end if;
end $$;

create or replace function ws_bump(p_col text) returns bigint language sql security definer set search_path = public as $$
  insert into ws_revs(col, rev) values (p_col, 1)
  on conflict (col) do update set rev = ws_revs.rev + 1 returning rev
$$;

-- ---------- تسجيل الدخول ----------
create or replace function ws_login(p_name text, p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare n text := btrim(coalesce(p_name,'')); c text := btrim(coalesce(p_code,''));
  lk text; a ws_attempts%rowtype; uname text; role text := 'student'; tk uuid; uid text; stu ws_students%rowtype;
  tn text;
begin
  if length(n) < 2 or length(n) > 60 or length(c) < 3 or length(c) > 80 then raise exception 'bad_credentials'; end if;
  lk := ws_nrm(n);
  select * into a from ws_attempts where k = lk;
  if found and a.first_at < now() - interval '10 minutes' then delete from ws_attempts where k = lk; a := null; end if;
  if a.n is not null and a.n >= 10 then raise exception 'too_many'; end if;

  if c = (select cfg.value from ws_config cfg where cfg.key='owner_code') then
    role := 'owner'; uname := n;
  else
    tn := ws_nrm(n);
    select * into stu from ws_students s
      where btrim(s.code) = c and (ws_nrm(s.name) = tn or ws_nrm(split_part(btrim(s.name),' ',1)) = tn)
      limit 1;
    if not found then
      insert into ws_attempts(k,n) values (lk,1) on conflict (k) do update set n = ws_attempts.n + 1;
      raise exception 'bad_credentials';
    end if;
    uname := btrim(stu.name);
  end if;
  delete from ws_attempts where k = lk;
  uid := 'u_' || left(md5(lower(uname)), 16);
  delete from ws_sessions where created < now() - interval '30 days';
  insert into ws_sessions(uid, username, role) values (uid, uname, role) returning token into tk;
  return jsonb_build_object('token', tk::text, 'username', uname, 'role', role, 'uid', uid);
end $$;

create or replace function ws_me(p_token text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record;
begin select * into u from ws_auth(p_token);
  return jsonb_build_object('username', u.o_user, 'role', u.o_role, 'uid', u.o_uid); end $$;

-- ---------- القراءة ----------
create or replace function ws_list(p_token text, p_col text, p_order text default 'ts', p_dir text default 'desc',
                                   p_limit int default 300, p_rev bigint default 0) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; r bigint; res jsonb; lim int := least(1000, greatest(1, coalesce(p_limit,300)));
        ord text := case when p_order ~ '^[A-Za-z0-9_]+$' then p_order else 'ts' end;
        dr text := case when lower(p_dir) = 'asc' then 'asc' else 'desc' end;
begin
  select * into u from ws_auth(p_token);
  if p_col not in ('content','settings','chat','chatimg','chataud','results') then raise exception 'not_found'; end if;
  select coalesce((select rev from ws_revs where col = p_col), 0) into r;
  if p_rev = r and r <> 0 then return jsonb_build_object('unchanged', true, 'rev', r); end if;
  execute format(
    'select coalesce(jsonb_agg(jsonb_build_object(''id'', t.id, ''data'', t.data)), ''[]''::jsonb)
       from (select id, data from ws_docs where col = $1 and ($1 <> ''results'' or $2 = ''owner'' or data->>''uid'' = $3)
             order by data->%L %s limit %s) t', ord, dr, lim)
    into res using p_col, u.o_role, u.o_uid;
  return jsonb_build_object('rev', r, 'docs', res);
end $$;

create or replace function ws_get(p_token text, p_col text, p_id text, p_rev bigint default 0) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; r bigint; d jsonb;
begin
  select * into u from ws_auth(p_token);
  if p_col not in ('content','settings','chat','chatimg','chataud','results') then raise exception 'not_found'; end if;
  select coalesce((select rev from ws_revs where col = p_col), 0) into r;
  if p_rev = r and r <> 0 then return jsonb_build_object('unchanged', true, 'rev', r); end if;
  select data into d from ws_docs where col = p_col and id = p_id;
  if d is not null and p_col = 'results' and u.o_role <> 'owner' and d->>'uid' <> u.o_uid then d := null; end if;
  return jsonb_build_object('rev', r, 'exists', d is not null, 'data', d);
end $$;

-- ---------- الكتابة (قواعد الصلاحيات هنا) ----------
create or replace function ws_chk_id(p_id text) returns void language plpgsql immutable as $$
begin if p_id is null or p_id !~ '^[A-Za-z0-9_.~:@+-]{1,200}$' then raise exception 'bad_request'; end if; end $$;

create or replace function ws_chat_clean(p jsonb, u_name text, u_uid text) returns jsonb language plpgsql stable as $$
declare txt text := left(btrim(coalesce(p->>'text','')), 300); o jsonb; k text; n int;
begin
  if txt = '' and coalesce(p->>'imgId','') = '' and coalesce(p->>'audId','') = '' and coalesce(p->>'vidUrl','') = '' then raise exception 'empty'; end if;
  if txt <> '' and ws_is_bad(txt) then raise exception 'banned'; end if;
  o := jsonb_build_object('name', u_name, 'uid', u_uid, 'text', txt, 'ts', ws_now_ms());
  foreach k in array array['imgId','audId','audT','vidId','vidName'] loop
    if jsonb_typeof(p->k) = 'string' then o := o || jsonb_build_object(k, left(p->>k, 120)); end if;
  end loop;
  if jsonb_typeof(p->'audN') = 'number' then n := least(12, greatest(0, (p->>'audN')::numeric::int)); o := o || jsonb_build_object('audN', n); end if;
  if jsonb_typeof(p->'vidUrl') = 'string' and (p->>'vidUrl') ~ '^(/uploads/[A-Za-z0-9]+|https://[^[:space:]]+)$' then
    o := o || jsonb_build_object('vidUrl', left(p->>'vidUrl', 300));
  end if;
  return o;
end $$;

create or replace function ws_add(p_token text, p_col text, p_data jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; nid text := substr(md5(random()::text || clock_timestamp()::text), 1, 20); d jsonb;
begin
  select * into u from ws_auth(p_token);
  if length(p_data::text) > 600000 then raise exception 'too_big'; end if;
  if p_col in ('content','settings') then
    if u.o_role <> 'owner' then raise exception 'forbidden'; end if;
    d := p_data;
  elsif p_col = 'chat' then
    d := ws_chat_clean(p_data, u.o_user, u.o_uid);
  else raise exception 'forbidden'; end if;
  insert into ws_docs(col,id,data) values (p_col, nid, d);
  perform ws_bump(p_col);
  return jsonb_build_object('id', nid);
end $$;

create or replace function ws_put(p_token text, p_col text, p_id text, p_data jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; ex jsonb; d jsonb; owner boolean;
begin
  select * into u from ws_auth(p_token); owner := (u.o_role = 'owner');
  perform ws_chk_id(p_id);
  if length(p_data::text) > 600000 then raise exception 'too_big'; end if;
  if p_col not in ('content','settings','chat','chatimg','chataud','results') then raise exception 'not_found'; end if;
  select data into ex from ws_docs where col = p_col and id = p_id;
  if p_col in ('content','settings') then
    if not owner then raise exception 'forbidden'; end if;
    d := p_data;
  elsif p_col in ('chatimg','chataud') then
    if ex is not null then raise exception 'forbidden'; end if;
    d := p_data || jsonb_build_object('uid', u.o_uid, 'ts', ws_now_ms());
  elsif p_col = 'results' then
    if ex is not null then raise exception 'forbidden'; end if;
    d := jsonb_build_object('uid', u.o_uid, 'name', u.o_user, 'ts', ws_now_ms(),
      'examId', left(coalesce(p_data->>'examId',''), 200), 'title', left(coalesce(p_data->>'title',''), 200),
      'subjectId', left(coalesce(p_data->>'subjectId',''), 200),
      'score', greatest(0, coalesce((p_data->>'score')::numeric, 0)), 'total', greatest(0, coalesce((p_data->>'total')::numeric, 0)),
      'pending', coalesce((p_data->>'pending')::boolean, false), 'secs', greatest(0, coalesce((p_data->>'secs')::numeric, 0)::int),
      'answers', case when jsonb_typeof(p_data->'answers') = 'array' then p_data->'answers' else '[]'::jsonb end);
  else raise exception 'forbidden'; end if;
  insert into ws_docs(col,id,data) values (p_col, p_id, d)
    on conflict (col,id) do update set data = excluded.data;
  perform ws_bump(p_col);
  return jsonb_build_object('ok', true);
end $$;

create or replace function ws_patch(p_token text, p_col text, p_id text, p_data jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; ex jsonb; d jsonb; txt text;
begin
  select * into u from ws_auth(p_token);
  perform ws_chk_id(p_id);
  if length(p_data::text) > 600000 then raise exception 'too_big'; end if;
  select data into ex from ws_docs where col = p_col and id = p_id;
  if p_col in ('content','settings') then
    if u.o_role <> 'owner' then raise exception 'forbidden'; end if;
    if ex is null then raise exception 'not_found'; end if;
    d := ex || p_data;
  elsif p_col = 'chat' then
    if ex is null then raise exception 'not_found'; end if;
    if ex->>'uid' <> u.o_uid then raise exception 'forbidden'; end if;
    if ws_now_ms() - (ex->>'ts')::bigint > 1800000 then raise exception 'edit_window_closed'; end if;
    txt := left(btrim(coalesce(p_data->>'text','')), 300);
    if txt = '' and coalesce(ex->>'imgId','') = '' then raise exception 'empty'; end if;
    if txt <> '' and ws_is_bad(txt) then raise exception 'banned'; end if;
    d := ex || jsonb_build_object('text', txt, 'edited', true, 'editedAt', ws_now_ms());
  else raise exception 'forbidden'; end if;
  update ws_docs set data = d where col = p_col and id = p_id;
  perform ws_bump(p_col);
  return jsonb_build_object('ok', true);
end $$;

create or replace function ws_del(p_token text, p_col text, p_id text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare u record; ex jsonb; owner boolean;
begin
  select * into u from ws_auth(p_token); owner := (u.o_role = 'owner');
  perform ws_chk_id(p_id);
  select data into ex from ws_docs where col = p_col and id = p_id;
  if p_col in ('content','settings','results') then
    if not owner then raise exception 'forbidden'; end if;
  elsif p_col in ('chat','chatimg','chataud') then
    if ex is not null and not owner and ex->>'uid' <> u.o_uid then raise exception 'forbidden'; end if;
  else raise exception 'forbidden'; end if;
  delete from ws_docs where col = p_col and id = p_id;
  perform ws_bump(p_col);
  return jsonb_build_object('ok', true);
end $$;

-- ---------- تصاريح رفع الملفات (Storage) ----------
create or replace function ws_ticket(p_token text) returns text
language plpgsql security definer set search_path = public as $$
declare u record; t text := md5(random()::text || clock_timestamp()::text || p_token);
begin
  select * into u from ws_auth(p_token);
  delete from ws_tickets where created < now() - interval '1 hour';
  insert into ws_tickets(ticket, kind, uid) values (t, case when u.o_role = 'owner' then 'pub' else 'chat' end, u.o_uid);
  return t;
end $$;

create or replace function ws_ticket_ok(p_ticket text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from ws_tickets where ticket = p_ticket and created > now() - interval '20 minutes')
$$;

-- ---------- الصلاحيات: الدوال فقط ----------
revoke all on function ws_login(text,text), ws_me(text), ws_list(text,text,text,text,int,bigint), ws_get(text,text,text,bigint),
  ws_add(text,text,jsonb), ws_put(text,text,text,jsonb), ws_patch(text,text,text,jsonb), ws_del(text,text,text),
  ws_ticket(text), ws_ticket_ok(text) from public;
grant execute on function ws_login(text,text), ws_me(text), ws_list(text,text,text,text,int,bigint), ws_get(text,text,text,bigint),
  ws_add(text,text,jsonb), ws_put(text,text,text,jsonb), ws_patch(text,text,text,jsonb), ws_del(text,text,text),
  ws_ticket(text), ws_ticket_ok(text) to anon, authenticated;

-- ---------- مخزن الملفات (PDF / PowerPoint / فيديو الشات) ----------
do $$
begin
  if exists (select 1 from information_schema.schemata where schema_name = 'storage') then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('files', 'files', true, 26214400, array[
      'application/pdf','application/vnd.ms-powerpoint','application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime','video/3gpp','audio/mp4','audio/mpeg','audio/ogg','audio/webm'])
    on conflict (id) do update set public = true, file_size_limit = 26214400, allowed_mime_types = excluded.allowed_mime_types;
    execute 'drop policy if exists ws_upload on storage.objects';
    execute $p$create policy ws_upload on storage.objects for insert to anon, authenticated
      with check (bucket_id = 'files' and public.ws_ticket_ok((storage.foldername(name))[1]))$p$;
  end if;
end $$;
