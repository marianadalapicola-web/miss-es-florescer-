-- MISSÕES FLORESCER — banco de dados (Supabase)
-- Pode rodar quantas vezes quiser: nada é duplicado. Pelo celular, rode em partes (Parte 1 a 10).

-- ===================== Parte 1 =====================
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'familia' check (role in ('psi', 'familia')),
  name text,
  photo_path text,
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'name', ''), split_part(new.email, '@', 1)))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ===================== Parte 2 =====================
create or replace function public.gen_invite_code()
returns text language plpgsql volatile set search_path = public, extensions as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := gen_random_bytes(10);
  out text := '';
begin
  for i in 0..9 loop
    out := out || substr(alphabet, (get_byte(bytes, i) % 32) + 1, 1);
  end loop;
  return out;
end $$;

create table if not exists public.patients (
  id uuid primary key default gen_random_uuid(),
  psi_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  name text not null,
  age int,
  guardian text,
  look jsonb not null default '{}'::jsonb,
  photo_path text,
  invite_code text not null unique default public.gen_invite_code(),
  created_at timestamptz not null default now()
);

create table if not exists public.family_links (
  patient_id uuid not null references public.patients(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (patient_id, user_id)
);

-- ===================== Parte 3 =====================
create table if not exists public.missions (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  title text not null,
  cat text not null,
  art text not null,
  stars int not null default 1,
  kid text not null,
  tip text not null default '',
  days int[] not null,
  start date not null default current_date,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.logs (
  mission_id uuid not null references public.missions(id) on delete cascade,
  day date not null,
  patient_id uuid not null references public.patients(id) on delete cascade,
  done boolean not null default true,
  done_by text not null default 'crianca',
  feeling text,
  parent_ok boolean not null default false,
  stars int not null default 1,
  updated_at timestamptz not null default now(),
  primary key (mission_id, day)
);

-- ===================== Parte 4 =====================
create table if not exists public.moods (
  patient_id uuid not null references public.patients(id) on delete cascade,
  day date not null,
  mood text not null,
  updated_at timestamptz not null default now(),
  primary key (patient_id, day)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  sender text not null check (sender in ('pais', 'psi')),
  author uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

create index if not exists patients_psi_idx on public.patients (psi_id);
create index if not exists family_links_user_idx on public.family_links (user_id);
create index if not exists missions_patient_idx on public.missions (patient_id);
create index if not exists logs_patient_day_idx on public.logs (patient_id, day);
create index if not exists messages_patient_idx on public.messages (patient_id, created_at);

-- ===================== Parte 5 =====================
create or replace function public.is_psi()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'psi');
$$;

create or replace function public.owns_patient(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from patients where id = p and psi_id = auth.uid());
$$;

create or replace function public.can_see_patient(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.owns_patient(p)
      or exists (select 1 from family_links where patient_id = p and user_id = auth.uid());
$$;

alter table public.profiles enable row level security;
alter table public.patients enable row level security;
alter table public.family_links enable row level security;
alter table public.missions enable row level security;
alter table public.logs enable row level security;
alter table public.moods enable row level security;
alter table public.messages enable row level security;

-- ===================== Parte 6 =====================
drop policy if exists "ver o proprio perfil" on public.profiles;
create policy "ver o proprio perfil" on public.profiles for select using (id = auth.uid());
drop policy if exists "editar o proprio perfil" on public.profiles;
create policy "editar o proprio perfil" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());
revoke update on public.profiles from anon, authenticated;
grant update (name, photo_path) on public.profiles to authenticated;

drop policy if exists "ver pacientes" on public.patients;
create policy "ver pacientes" on public.patients for select using (public.can_see_patient(id));
drop policy if exists "psi cria paciente" on public.patients;
create policy "psi cria paciente" on public.patients for insert with check (psi_id = auth.uid() and public.is_psi());
drop policy if exists "psi edita paciente" on public.patients;
create policy "psi edita paciente" on public.patients for update using (psi_id = auth.uid()) with check (psi_id = auth.uid());
drop policy if exists "psi exclui paciente" on public.patients;
create policy "psi exclui paciente" on public.patients for delete using (psi_id = auth.uid());
revoke update on public.patients from anon, authenticated;
grant update (name, age, guardian, look) on public.patients to authenticated;

drop policy if exists "ver vinculos" on public.family_links;
create policy "ver vinculos" on public.family_links for select using (user_id = auth.uid() or public.owns_patient(patient_id));
drop policy if exists "psi remove vinculo" on public.family_links;
create policy "psi remove vinculo" on public.family_links for delete using (public.owns_patient(patient_id));

-- ===================== Parte 7 =====================
drop policy if exists "ver missoes" on public.missions;
create policy "ver missoes" on public.missions for select using (public.can_see_patient(patient_id));
drop policy if exists "psi cria missao" on public.missions;
create policy "psi cria missao" on public.missions for insert with check (public.owns_patient(patient_id));
drop policy if exists "psi edita missao" on public.missions;
create policy "psi edita missao" on public.missions for update using (public.owns_patient(patient_id)) with check (public.owns_patient(patient_id));
drop policy if exists "psi exclui missao" on public.missions;
create policy "psi exclui missao" on public.missions for delete using (public.owns_patient(patient_id));

drop policy if exists "ver registros" on public.logs;
create policy "ver registros" on public.logs for select using (public.can_see_patient(patient_id));
drop policy if exists "criar registro" on public.logs;
create policy "criar registro" on public.logs for insert with check (public.can_see_patient(patient_id) and exists (select 1 from public.missions m where m.id = mission_id and m.patient_id = logs.patient_id));
drop policy if exists "editar registro" on public.logs;
create policy "editar registro" on public.logs for update using (public.can_see_patient(patient_id)) with check (public.can_see_patient(patient_id) and exists (select 1 from public.missions m where m.id = mission_id and m.patient_id = logs.patient_id));
drop policy if exists "apagar registro" on public.logs;
create policy "apagar registro" on public.logs for delete using (public.can_see_patient(patient_id));

-- ===================== Parte 8 =====================
drop policy if exists "ver humor" on public.moods;
create policy "ver humor" on public.moods for select using (public.can_see_patient(patient_id));
drop policy if exists "criar humor" on public.moods;
create policy "criar humor" on public.moods for insert with check (public.can_see_patient(patient_id));
drop policy if exists "editar humor" on public.moods;
create policy "editar humor" on public.moods for update using (public.can_see_patient(patient_id)) with check (public.can_see_patient(patient_id));
drop policy if exists "apagar humor" on public.moods;
create policy "apagar humor" on public.moods for delete using (public.can_see_patient(patient_id));

drop policy if exists "ver recados" on public.messages;
create policy "ver recados" on public.messages for select using (public.can_see_patient(patient_id));
drop policy if exists "enviar recado" on public.messages;
create policy "enviar recado" on public.messages for insert with check (author = auth.uid() and public.can_see_patient(patient_id) and sender = case when public.owns_patient(patient_id) then 'psi' else 'pais' end);

-- ===================== Parte 9 =====================
create or replace function public.join_patient(code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare pid uuid; clean text := upper(regexp_replace(coalesce(code, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  if auth.uid() is null then raise exception 'not_authenticated'; end if;
  if (select role from profiles where id = auth.uid()) = 'psi' then raise exception 'psi_cannot_join'; end if;
  select id into pid from patients where invite_code = clean;
  if pid is null then raise exception 'invalid_code'; end if;
  insert into family_links (patient_id, user_id) values (pid, auth.uid()) on conflict do nothing;
  return pid;
end $$;

create or replace function public.regenerate_invite(p uuid)
returns text language plpgsql security definer set search_path = public as $$
declare c text;
begin
  if not public.owns_patient(p) then raise exception 'forbidden'; end if;
  c := public.gen_invite_code();
  update patients set invite_code = c where id = p;
  return c;
end $$;

create or replace function public.set_patient_photo(p uuid, path text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.can_see_patient(p) then raise exception 'forbidden'; end if;
  if path is not null and path <> 'patients/' || p::text || '.jpg' then raise exception 'bad_path'; end if;
  update patients set photo_path = path where id = p;
end $$;

create or replace function public.stars_before(since date)
returns table (patient_id uuid, stars bigint) language sql stable security invoker set search_path = public as $$
  select l.patient_id, sum(l.stars)::bigint from public.logs l where l.done and l.day < since group by l.patient_id;
$$;

revoke execute on function public.join_patient(text), public.regenerate_invite(uuid), public.set_patient_photo(uuid, text), public.stars_before(date) from public, anon;
grant execute on function public.join_patient(text), public.regenerate_invite(uuid), public.set_patient_photo(uuid, text), public.stars_before(date) to authenticated;

-- ===================== Parte 10 =====================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', false, 1048576, array['image/jpeg'])
on conflict (id) do nothing;

create or replace function public.photo_allowed(obj_name text)
returns boolean language plpgsql stable security definer set search_path = public as $$
declare folder text := split_part(obj_name, '/', 1); file text := split_part(obj_name, '/', 2); id_txt text;
begin
  if split_part(obj_name, '/', 3) <> '' or right(file, 4) <> '.jpg' then return false; end if;
  id_txt := left(file, length(file) - 4);
  if folder = 'psi' then return id_txt = auth.uid()::text; end if;
  if folder = 'patients' then return public.can_see_patient(id_txt::uuid); end if;
  return false;
exception when others then return false;
end $$;

drop policy if exists "fotos: ver" on storage.objects;
create policy "fotos: ver" on storage.objects for select to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name));
drop policy if exists "fotos: enviar" on storage.objects;
create policy "fotos: enviar" on storage.objects for insert to authenticated with check (bucket_id = 'fotos' and public.photo_allowed(name));
drop policy if exists "fotos: trocar" on storage.objects;
create policy "fotos: trocar" on storage.objects for update to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name)) with check (bucket_id = 'fotos' and public.photo_allowed(name));
drop policy if exists "fotos: apagar" on storage.objects;
create policy "fotos: apagar" on storage.objects for delete to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name));

do $$
declare t text;
begin
  foreach t in array array['logs', 'moods', 'messages', 'missions'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ===== Multi-psicólogas: perfil, pedidos e administradora =====
alter table public.profiles add column if not exists email text;
alter table public.profiles add column if not exists crp text;
alter table public.profiles add column if not exists wants_psi boolean not null default false;
alter table public.profiles add column if not exists is_admin boolean not null default false;

update public.profiles p set email = u.email from auth.users u where u.id = p.id and p.email is null;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, email, crp, wants_psi)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data->>'name', ''), split_part(new.email, '@', 1)),
    new.email,
    nullif(new.raw_user_meta_data->>'crp', ''),
    coalesce((new.raw_user_meta_data->>'wants_psi')::boolean, false)
  )
  on conflict (id) do nothing;
  return new;
end $$;

grant update (name, photo_path, crp, wants_psi) on public.profiles to authenticated;
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and is_admin);
$$;

create or replace function public.admin_list_users()
returns table (id uuid, name text, email text, crp text, role text, wants_psi boolean, is_admin boolean, created_at timestamptz, patients bigint)
language sql stable security definer set search_path = public as $$
  select p.id, p.name, p.email, p.crp, p.role, p.wants_psi, p.is_admin, p.created_at,
         (select count(*) from patients x where x.psi_id = p.id)
  from profiles p
  where public.is_admin() and (p.role = 'psi' or p.wants_psi)
  order by p.created_at desc;
$$;

create or replace function public.admin_set_psi(target uuid, approve boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update profiles set role = case when approve then 'psi' else 'familia' end, wants_psi = false where id = target;
end $$;

create or replace function public.patient_psi(p uuid)
returns table (name text, crp text) language sql stable security definer set search_path = public as $$
  select pr.name, pr.crp from patients pt join profiles pr on pr.id = pt.psi_id
  where pt.id = p and public.can_see_patient(p);
$$;

revoke execute on function public.admin_list_users(), public.admin_set_psi(uuid, boolean), public.patient_psi(uuid) from public, anon;
grant execute on function public.admin_list_users(), public.admin_set_psi(uuid, boolean), public.patient_psi(uuid) to authenticated;
update public.profiles set is_admin = true where email = 'marianadalapicola@gmail.com';

-- ===== Clínicas, suspensão e transferência de pacientes =====
create table if not exists public.clinics (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);
alter table public.clinics enable row level security;

alter table public.profiles add column if not exists clinic_id uuid references public.clinics(id) on delete set null;
alter table public.profiles add column if not exists suspended boolean not null default false;

create or replace function public.is_psi()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'psi' and not suspended);
$$;

create or replace function public.owns_patient(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from patients x join profiles pr on pr.id = x.psi_id
                 where x.id = p and x.psi_id = auth.uid() and pr.role = 'psi' and not pr.suspended);
$$;
drop function if exists public.admin_list_users();
create function public.admin_list_users()
returns table (id uuid, name text, email text, crp text, role text, wants_psi boolean, is_admin boolean, created_at timestamptz, patients bigint, clinic_id uuid, clinic_name text, suspended boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.name, p.email, p.crp, p.role, p.wants_psi, p.is_admin, p.created_at,
         (select count(*) from patients x where x.psi_id = p.id), p.clinic_id, c.name, p.suspended
  from profiles p left join clinics c on c.id = p.clinic_id
  where public.is_admin() and (p.role = 'psi' or p.wants_psi)
  order by p.created_at desc;
$$;

create or replace function public.admin_list_clinics()
returns table (id uuid, name text) language sql stable security definer set search_path = public as $$
  select c.id, c.name from clinics c where public.is_admin() order by c.name;
$$;

create or replace function public.admin_save_clinic(cid uuid, nm text)
returns uuid language plpgsql security definer set search_path = public as $$
declare r uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if nullif(trim(nm), '') is null then raise exception 'nome vazio'; end if;
  if cid is null then insert into clinics (name) values (trim(nm)) returning id into r;
  else update clinics set name = trim(nm) where id = cid returning id into r; end if;
  return r;
end $$;

create or replace function public.admin_delete_clinic(cid uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  delete from clinics where id = cid;
end $$;

create or replace function public.admin_set_clinic(target uuid, cid uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update profiles set clinic_id = cid where id = target;
end $$;

create or replace function public.admin_set_suspended(target uuid, flag boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if target = auth.uid() then raise exception 'não suspenda a própria conta'; end if;
  update profiles set suspended = flag where id = target;
end $$;

create or replace function public.admin_transfer_patients(from_id uuid, to_id uuid)
returns integer language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if from_id = to_id then raise exception 'origem e destino iguais'; end if;
  if not exists (select 1 from profiles where id = to_id and role = 'psi' and not suspended) then
    raise exception 'destino precisa ser psicóloga ativa';
  end if;
  update patients set psi_id = to_id where psi_id = from_id;
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.admin_list_users(), public.admin_list_clinics(), public.admin_save_clinic(uuid, text), public.admin_delete_clinic(uuid), public.admin_set_clinic(uuid, uuid), public.admin_set_suspended(uuid, boolean), public.admin_transfer_patients(uuid, uuid) from public, anon;
grant execute on function public.admin_list_users(), public.admin_list_clinics(), public.admin_save_clinic(uuid, text), public.admin_delete_clinic(uuid), public.admin_set_clinic(uuid, uuid), public.admin_set_suspended(uuid, boolean), public.admin_transfer_patients(uuid, uuid) to authenticated;

-- ===== Adolescentes: personagens 3D, cenários, visão dos pais e diário =====
-- A psicóloga decide, por paciente, se a família vê a aba "Pais".
alter table public.patients add column if not exists parents_on boolean not null default true;
grant update (name, age, guardian, look, parents_on) on public.patients to authenticated;

-- O jovem (ou a família) escolhe o personagem e o cenário sem poder mexer no resto do cadastro.
create or replace function public.set_patient_avatar(p uuid, ch text, sc text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.can_see_patient(p) then raise exception 'forbidden'; end if;
  if ch is not null and ch !~ '^[a-z0-9-]{1,40}$' then raise exception 'personagem inválido'; end if;
  if sc is not null and sc !~ '^[a-z0-9-]{1,40}$' then raise exception 'cenário inválido'; end if;
  update patients set look = coalesce(look, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object('character', ch, 'scene', sc)) where id = p;
end $$;
revoke execute on function public.set_patient_avatar(uuid, text, text) from public, anon;
grant execute on function public.set_patient_avatar(uuid, text, text) to authenticated;

-- Diário: o jovem escreve, só a psicóloga dele lê (nem a família nem o próprio aparelho veem de volta).
create table if not exists public.diary (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  author uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  mood text,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists diary_patient_idx on public.diary (patient_id, created_at);
alter table public.diary enable row level security;
drop policy if exists "diario: psicologa le" on public.diary;
create policy "diario: psicologa le" on public.diary for select using (public.owns_patient(patient_id));
drop policy if exists "diario: jovem escreve" on public.diary;
create policy "diario: jovem escreve" on public.diary for insert with check (author = auth.uid() and public.can_see_patient(patient_id) and not public.owns_patient(patient_id));

do $$
begin
  execute 'alter publication supabase_realtime add table public.diary';
exception when duplicate_object then null;
end $$;
