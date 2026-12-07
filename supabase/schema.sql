-- =====================================================================
-- MISSÕES FLORESCER — banco de dados (Supabase)
-- Cole este arquivo inteiro em: Supabase > SQL Editor > New query > Run
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------
-- Perfis (um por pessoa que faz login)
-- role = 'psi' (psicóloga) ou 'familia' (pais/responsáveis)
-- ---------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  role        text not null default 'familia' check (role in ('psi', 'familia')),
  name        text,
  photo_path  text,
  created_at  timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'name', ''), split_part(new.email, '@', 1)));
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Código de convite: 10 caracteres sem letras/números confundíveis
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- Pacientes, vínculos com famílias, missões e registros
-- ---------------------------------------------------------------------
create table public.patients (
  id           uuid primary key default gen_random_uuid(),
  psi_id       uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  name         text not null check (length(name) between 1 and 80),
  age          int check (age between 0 and 25),
  guardian     text,
  look         jsonb not null default '{}'::jsonb,
  photo_path   text,
  invite_code  text not null unique default public.gen_invite_code(),
  created_at   timestamptz not null default now()
);

create table public.family_links (
  patient_id  uuid not null references public.patients(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (patient_id, user_id)
);

create table public.missions (
  id          uuid primary key default gen_random_uuid(),
  patient_id  uuid not null references public.patients(id) on delete cascade,
  title       text not null check (length(title) between 1 and 120),
  cat         text not null,
  art         text not null,
  stars       int  not null default 1 check (stars between 1 and 3),
  kid         text not null,
  tip         text not null default '',
  days        int[] not null check (array_length(days, 1) between 1 and 7),
  start       date not null default current_date,
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);

create table public.logs (
  mission_id  uuid not null references public.missions(id) on delete cascade,
  day         date not null,
  patient_id  uuid not null references public.patients(id) on delete cascade,
  done        boolean not null default true,
  done_by     text not null default 'crianca' check (done_by in ('crianca', 'pais')),
  feeling     text check (feeling in ('feliz','tranquilo','pensativo','ansioso','triste')),
  parent_ok   boolean not null default false,
  stars       int not null default 1 check (stars between 1 and 3),
  updated_at  timestamptz not null default now(),
  primary key (mission_id, day)
);

create table public.moods (
  patient_id  uuid not null references public.patients(id) on delete cascade,
  day         date not null,
  mood        text not null check (mood in ('feliz','tranquilo','pensativo','ansioso','triste')),
  updated_at  timestamptz not null default now(),
  primary key (patient_id, day)
);

create table public.messages (
  id          uuid primary key default gen_random_uuid(),
  patient_id  uuid not null references public.patients(id) on delete cascade,
  sender      text not null check (sender in ('pais', 'psi')),
  author      uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body        text not null check (length(body) between 1 and 2000),
  created_at  timestamptz not null default now()
);

create index on public.patients (psi_id);
create index on public.family_links (user_id);
create index on public.missions (patient_id);
create index on public.logs (patient_id, day);
create index on public.messages (patient_id, created_at);

-- ---------------------------------------------------------------------
-- Funções de permissão
-- ---------------------------------------------------------------------
create or replace function public.is_psi()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'psi');
$$;

-- a psicóloga responsável pelo paciente
create or replace function public.owns_patient(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from patients where id = p and psi_id = auth.uid());
$$;

-- psicóloga responsável OU família vinculada
create or replace function public.can_see_patient(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.owns_patient(p)
      or exists (select 1 from family_links where patient_id = p and user_id = auth.uid());
$$;

-- ---------------------------------------------------------------------
-- Regras de acesso (Row Level Security)
-- ---------------------------------------------------------------------
alter table public.profiles     enable row level security;
alter table public.patients     enable row level security;
alter table public.family_links enable row level security;
alter table public.missions     enable row level security;
alter table public.logs         enable row level security;
alter table public.moods        enable row level security;
alter table public.messages     enable row level security;

-- perfis: cada um vê e edita só o próprio (e nunca muda o próprio papel)
create policy "ver o proprio perfil" on public.profiles for select using (id = auth.uid());
create policy "editar o proprio perfil" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());
revoke update on public.profiles from anon, authenticated;
grant update (name, photo_path) on public.profiles to authenticated;

-- pacientes: psicóloga cria e edita os seus; família só lê os vinculados
create policy "ver pacientes" on public.patients for select using (public.can_see_patient(id));
create policy "psi cria paciente" on public.patients for insert with check (psi_id = auth.uid() and public.is_psi());
create policy "psi edita paciente" on public.patients for update using (psi_id = auth.uid()) with check (psi_id = auth.uid());
create policy "psi exclui paciente" on public.patients for delete using (psi_id = auth.uid());
revoke update on public.patients from anon, authenticated;
grant update (name, age, guardian, look) on public.patients to authenticated;

-- vínculos: família vê os seus; psicóloga vê e remove os dos seus pacientes
create policy "ver vinculos" on public.family_links for select using (user_id = auth.uid() or public.owns_patient(patient_id));
create policy "psi remove vinculo" on public.family_links for delete using (public.owns_patient(patient_id));

-- missões: só a psicóloga cria/edita; família lê
create policy "ver missoes" on public.missions for select using (public.can_see_patient(patient_id));
create policy "psi cria missao" on public.missions for insert with check (public.owns_patient(patient_id));
create policy "psi edita missao" on public.missions for update using (public.owns_patient(patient_id)) with check (public.owns_patient(patient_id));
create policy "psi exclui missao" on public.missions for delete using (public.owns_patient(patient_id));

-- registros das missões e humor: família e psicóloga do paciente
create policy "ver registros" on public.logs for select using (public.can_see_patient(patient_id));
create policy "criar registro" on public.logs for insert with check (
  public.can_see_patient(patient_id)
  and exists (select 1 from public.missions m where m.id = mission_id and m.patient_id = logs.patient_id));
create policy "editar registro" on public.logs for update using (public.can_see_patient(patient_id)) with check (
  public.can_see_patient(patient_id)
  and exists (select 1 from public.missions m where m.id = mission_id and m.patient_id = logs.patient_id));
create policy "apagar registro" on public.logs for delete using (public.can_see_patient(patient_id));

create policy "ver humor" on public.moods for select using (public.can_see_patient(patient_id));
create policy "criar humor" on public.moods for insert with check (public.can_see_patient(patient_id));
create policy "editar humor" on public.moods for update using (public.can_see_patient(patient_id)) with check (public.can_see_patient(patient_id));
create policy "apagar humor" on public.moods for delete using (public.can_see_patient(patient_id));

-- recados: quem vê o paciente lê; quem envia assina como 'psi' ou 'pais' conforme o papel real
create policy "ver recados" on public.messages for select using (public.can_see_patient(patient_id));
create policy "enviar recado" on public.messages for insert with check (
  author = auth.uid()
  and public.can_see_patient(patient_id)
  and sender = case when public.owns_patient(patient_id) then 'psi' else 'pais' end);

-- ---------------------------------------------------------------------
-- Ações especiais (RPC)
-- ---------------------------------------------------------------------
-- família entra com o código de convite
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

-- psicóloga gera um código novo (o antigo deixa de valer)
create or replace function public.regenerate_invite(p uuid)
returns text language plpgsql security definer set search_path = public as $$
declare c text;
begin
  if not public.owns_patient(p) then raise exception 'forbidden'; end if;
  c := public.gen_invite_code();
  update patients set invite_code = c where id = p;
  return c;
end $$;

-- foto do paciente: psicóloga ou família vinculada podem trocar
create or replace function public.set_patient_photo(p uuid, path text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.can_see_patient(p) then raise exception 'forbidden'; end if;
  if path is not null and path <> 'patients/' || p::text || '.jpg' then raise exception 'bad_path'; end if;
  update patients set photo_path = path where id = p;
end $$;

-- estrelas acumuladas antes da janela que o app carrega (respeita as regras de acesso)
create or replace function public.stars_before(since date)
returns table (patient_id uuid, stars bigint) language sql stable security invoker set search_path = public as $$
  select l.patient_id, sum(l.stars)::bigint from public.logs l where l.done and l.day < since group by l.patient_id;
$$;

revoke execute on function public.join_patient(text), public.regenerate_invite(uuid), public.set_patient_photo(uuid, text), public.stars_before(date) from public, anon;
grant execute on function public.join_patient(text), public.regenerate_invite(uuid), public.set_patient_photo(uuid, text), public.stars_before(date) to authenticated;

-- ---------------------------------------------------------------------
-- Fotos (Storage, bucket privado)
--   patients/<id do paciente>.jpg  — psicóloga e família do paciente
--   psi/<id da psicóloga>.jpg      — só a própria psicóloga
-- ---------------------------------------------------------------------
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

create policy "fotos: ver" on storage.objects for select to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name));
create policy "fotos: enviar" on storage.objects for insert to authenticated with check (bucket_id = 'fotos' and public.photo_allowed(name));
create policy "fotos: trocar" on storage.objects for update to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name)) with check (bucket_id = 'fotos' and public.photo_allowed(name));
create policy "fotos: apagar" on storage.objects for delete to authenticated using (bucket_id = 'fotos' and public.photo_allowed(name));

-- ---------------------------------------------------------------------
-- Tempo real: a psicóloga vê na hora o que a família marca
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.logs, public.moods, public.messages, public.missions;
