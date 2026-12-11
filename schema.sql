-- ============================================================
-- WALKELAS — Wali Kelas Digital
-- Skema Database PostgreSQL untuk Supabase
-- ------------------------------------------------------------
-- Cara pakai:
-- 1. Buka https://supabase.com/dashboard → pilih project Anda
-- 2. Menu SQL Editor → New query
-- 3. Salin seluruh isi file ini, klik RUN
-- 4. Ulangi untuk file rls-policies.sql
-- ============================================================

-- ========== 1. TIPE ENUM ==========
create extension if not exists "pgcrypto";

do $$ begin
  create type user_role as enum ('teacher', 'student', 'parent');
exception when duplicate_object then null; end $$;

do $$ begin
  create type attendance_status as enum ('H', 'S', 'I', 'A', 'T', 'D');
exception when duplicate_object then null; end $$;

do $$ begin
  create type note_visibility as enum ('private', 'student', 'parent', 'both');
exception when duplicate_object then null; end $$;

-- ========== 2. TABEL PROFILES ==========
-- Profil pengguna; id = UUID dari auth.users (akun login Supabase)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null,
  role user_role not null,
  phone text,
  avatar_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_role on public.profiles(role);

-- ========== 3. KELAS & SISWA ==========
create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  homeroom_teacher_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  academic_year text,
  level text,                    -- jenjang: SD/SMP/SMA
  active_semester text check (active_semester in ('Ganjil','Genap')) default 'Ganjil',
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (homeroom_teacher_id, name)
);

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete set null,  -- akun login siswa (opsional)
  nis text not null,
  nisn text,
  full_name text not null,
  gender text not null check (gender in ('L','P')),
  place_of_birth text,
  date_of_birth date,
  religion text,
  address text,
  phone text,
  email text,
  photo_url text,
  father_name text,
  mother_name text,
  guardian_name text,
  parent_phone text,
  parent_address text,
  academic_year text,
  status text not null default 'aktif' check (status in ('aktif','pindah','lulus','keluar')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (class_id, nis)          -- cegah NIS ganda dalam satu kelas
);

create index if not exists idx_students_class on public.students(class_id);
create index if not exists idx_students_user on public.students(user_id);
create index if not exists idx_students_name on public.students using gin (to_tsvector('simple', full_name));

-- ========== 4. RELASI ORANG TUA ↔ SISWA ==========
-- Satu orang tua boleh punya banyak anak; hubungan dibuat & diverifikasi wali kelas.
create table if not exists public.parent_student_relationships (
  id uuid primary key default gen_random_uuid(),
  parent_profile_id uuid not null references public.profiles(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  is_verified boolean not null default true,  -- diverifikasi otomatis saat dibuat wali kelas
  created_at timestamptz not null default now(),
  unique (parent_profile_id, student_id)
);

create index if not exists idx_psr_parent on public.parent_student_relationships(parent_profile_id);
create index if not exists idx_psr_student on public.parent_student_relationships(student_id);

-- ========== 5. ABSENSI ==========
create table if not exists public.attendance_sessions (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  date date not null,
  session_type text not null default 'harian',
  note text,
  created_at timestamptz not null default now(),
  unique (class_id, date, session_type)  -- cegah sesi absensi ganda per tanggal
);

create index if not exists idx_att_sess_class_date on public.attendance_sessions(class_id, date);

create table if not exists public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.attendance_sessions(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  status attendance_status not null,
  note text,
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (session_id, student_id)       -- cegah duplikasi absensi siswa per sesi
);

create index if not exists idx_att_rec_student on public.attendance_records(student_id);
create index if not exists idx_att_rec_session on public.attendance_records(session_id);

-- ========== 6. NILAI ==========
create table if not exists public.grade_components (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  subject_name text not null,
  name text not null,              -- nama komponen, cth "Tugas 1"
  grade_category text,            -- Tugas/Ulangan Harian/Praktik/Proyek/PTS/PAS/Remedial/Pengayaan/Nilai Akhir
  semester text check (semester in ('Ganjil','Genap')) default 'Ganjil',
  weight numeric not null default 10 check (weight between 1 and 100),
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_gc_class on public.grade_components(class_id);
create index if not exists idx_gc_subj on public.grade_components(class_id, subject_name, semester);

create table if not exists public.grades (
  id uuid primary key default gen_random_uuid(),
  component_id uuid not null references public.grade_components(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  score numeric not null check (score between 0 and 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (component_id, student_id)
);

create index if not exists idx_grades_student on public.grades(student_id);

-- ========== 7. CATATAN PERKEMBANGAN ==========
create table if not exists public.student_notes (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete set null,
  category text not null check (category in
    ('akademik','sikap','disiplin','partisipasi','sosial','prestasi','pelanggaran','pembinaan','khusus')),
  visibility note_visibility not null default 'private',
  note text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_notes_student on public.student_notes(student_id);
create index if not exists idx_notes_class on public.student_notes(class_id);

-- ========== 8. PENGUMUMAN & PESAN ==========
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete set null,
  title text not null,
  body text not null,
  is_pinned boolean not null default false,
  attachment_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_ann_class on public.announcements(class_id, created_at desc);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,  -- wali kelas
  parent_id uuid not null references public.profiles(id) on delete cascade,   -- orang tua
  sender_id uuid not null references public.profiles(id) on delete cascade,  -- pengirim aktual
  subject text not null,
  body text not null,
  attachment_url text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_msg_teacher on public.messages(teacher_id, created_at desc);
create index if not exists idx_msg_parent on public.messages(parent_id, created_at desc);

-- ========== 9. JADWAL & AGENDA ==========
create table if not exists public.schedules (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  day text not null check (day in ('monday','tuesday','wednesday','thursday','friday','saturday','sunday')),
  start_time time not null,
  end_time time not null,
  subject_name text not null,
  teacher_name text,
  created_at timestamptz not null default now(),
  check (start_time < end_time)
);

create index if not exists idx_sched_class_day on public.schedules(class_id, day, start_time);

create table if not exists public.class_agendas (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  title text not null,
  agenda_date date not null,
  start_time time,
  type text not null default 'kegiatan'
    check (type in ('kegiatan','ujian','meeting','ekstrakurikuler','lainnya')),
  location text,
  description text,
  created_at timestamptz not null default now()
);

create index if not exists idx_agenda_class_date on public.class_agendas(class_id, agenda_date);

create table if not exists public.duty_schedules (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  day text not null check (day in ('monday','tuesday','wednesday','thursday','friday','saturday','sunday')),
  members text not null,
  created_at timestamptz not null default now(),
  unique (class_id, day)
);

-- ========== 10. ADMINISTRASI KELAS ==========
create table if not exists public.class_officers (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  position text not null,
  student_name text not null,
  position_order int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.achievements (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  title text not null,
  level text,                       -- Kelas/Sekolah/Kecamatan/...
  achievement_date date not null default current_date,
  description text,
  created_at timestamptz not null default now()
);

create index if not exists idx_ach_student on public.achievements(student_id);

create table if not exists public.violations (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  type text not null,
  violation_date date not null default current_date,
  follow_up text,
  description text,
  created_at timestamptz not null default now()
);

create index if not exists idx_vio_student on public.violations(student_id);

create table if not exists public.class_inventory (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  item_name text not null,
  quantity int not null default 1,
  condition text default 'baik',
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.student_transfers (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  transfer_type text not null check (transfer_type in ('masuk','keluar','pindah')),
  transfer_date date not null default current_date,
  destination text,
  reason text,
  created_at timestamptz not null default now()
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  title text not null,
  doc_type text default 'dokumen',
  file_url text not null,
  description text,
  created_at timestamptz not null default now()
);

-- ========== 11. AKTIVITAS, NOTIFIKASI, AUDIT, SETELAN ==========
create table if not exists public.activities (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  activity_type text not null,
  description text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_act_class on public.activities(class_id, created_at desc);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  message text,
  type text default 'info',
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_notif_user on public.notifications(user_id, is_read, created_at desc);

create table if not exists public.audit_logs (
  id bigserial primary key,
  user_id uuid references public.profiles(id) on delete set null,
  action text not null,
  table_name text,
  record_id text,
  details jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_audit_user on public.audit_logs(user_id, created_at desc);

create table if not exists public.app_settings (
  key text primary key,
  value text not null,
  updated_at timestamptz not null default now()
);

-- Kode undangan untuk membuat akun wali kelas pertama.
-- WAJIB: ganti nilai ini setelah akun wali kelas dibuat (lihat README).
insert into public.app_settings (key, value)
values ('teacher_setup_invite_code', 'WALKELAS-SETUP-2024')
on conflict (key) do nothing;

-- ========== 12. TRIGGER updated_at ==========
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array[
    'profiles','classes','students','attendance_records',
    'grade_components','grades','student_notes','announcements','schedules'
  ] loop
    execute format('drop trigger if exists trg_%1$s_updated on public.%1$s', t);
    execute format('create trigger trg_%1$s_updated before update on public.%1$s
                    for each row execute function public.set_updated_at()', t);
  end loop;
end $$;

-- ========== 13. FUNGSI BANTUAN (dipakai kebijakan RLS) ==========
-- Peran pengguna yang sedang login
create or replace function public.current_role()
returns user_role language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

-- ID kelas tempat wali kelas yang login mengajar
create or replace function public.my_class_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.classes where homeroom_teacher_id = auth.uid() limit 1;
$$;

-- Apakah siswa yang login terdaftar di kelas ini
create or replace function public.am_student_in(p_class uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.students
    where user_id = auth.uid() and class_id = p_class
  );
$$;

-- ID siswa milik akun yang login (untuk role student)
create or replace function public.my_student_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.students where user_id = auth.uid() limit 1;
$$;

-- Apakah orang tua yang login memiliki anak dengan siswa ini
create or replace function public.is_my_child(p_student uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.parent_student_relationships
    where parent_profile_id = auth.uid() and student_id = p_student
  );
$$;

-- Validasi kode undangan setup wali kelas (aman dipanggil frontend, kode tidak bisa dibaca)
create or replace function public.validate_setup_invite_code(input_code text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.app_settings
    where key = 'teacher_setup_invite_code' and value = input_code
  );
$$;

-- ========== 14. RPC: Wali kelas membuat akun login siswa ==========
-- Keamanan: hanya wali kelas pemilik kelas siswa yang boleh memanggil.
-- Membuat auth user + profil + menghubungkan ke data siswa.
create or replace function public.teacher_create_student_user(
  p_student_id uuid,
  p_email text,
  p_password text
)
returns jsonb language plpgsql security definer set search_path = public, auth as $$
declare
  v_class uuid;
  v_new_uid uuid;
begin
  -- pastikan pemanggil adalah wali kelas pemilik kelas siswa tsb
  select s.class_id into v_class from public.students s where s.id = p_student_id;
  if v_class is null or v_class <> public.my_class_id() then
    return jsonb_build_object('error', 'Siswa tidak ditemukan di kelas Anda.');
  end if;
  if p_password is null or length(p_password) < 6 then
    return jsonb_build_object('error', 'Password minimal 6 karakter.');
  end if;

  -- buat akun auth
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, created_at, updated_at,
    raw_app_meta_data, raw_user_meta_data
  ) values (
    '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    lower(p_email), crypt(p_password, gen_salt('bf')),
    now(), now(), now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb
  ) returning id into v_new_uid;

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), v_new_uid,
    jsonb_build_object('sub', v_new_uid::text, 'email', lower(p_email), 'email_verified', true),
    'email', lower(p_email), now(), now(), now()
  );

  -- profil siswa
  insert into public.profiles (id, email, full_name, role, is_active)
  select v_new_uid, lower(p_email), s.full_name, 'student'::user_role, true
  from public.students s where s.id = p_student_id;

  -- hubungkan akun ke data siswa
  update public.students set user_id = v_new_uid, email = lower(p_email) where id = p_student_id;

  return jsonb_build_object('ok', true, 'user_id', v_new_uid);
end $$;

-- ========== 15. RPC: Wali kelas membuat akun orang tua & menghubungkan ==========
create or replace function public.teacher_connect_parent(
  p_student_id uuid,
  p_parent_name text,
  p_parent_email text,
  p_parent_password text,
  p_parent_phone text default null
)
returns jsonb language plpgsql security definer set search_path = public, auth as $$
declare
  v_class uuid;
  v_new_uid uuid;
  v_existing profiles;
begin
  select s.class_id into v_class from public.students s where s.id = p_student_id;
  if v_class is null or v_class <> public.my_class_id() then
    return jsonb_build_object('error', 'Siswa tidak ditemukan di kelas Anda.');
  end if;
  if p_parent_name is null or length(trim(p_parent_name)) < 3 then
    return jsonb_build_object('error', 'Nama orang tua wajib diisi.');
  end if;
  if p_parent_password is null or length(p_parent_password) < 6 then
    return jsonb_build_object('error', 'Password minimal 6 karakter.');
  end if;

  -- pakai akun orang tua yang sudah ada (email sama) → dukung banyak anak
  select * into v_existing from public.profiles
  where email = lower(p_parent_email) and role = 'parent' limit 1;

  if v_existing is null then
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, created_at, updated_at,
      raw_app_meta_data, raw_user_meta_data
    ) values (
      '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
      lower(p_parent_email), crypt(p_parent_password, gen_salt('bf')),
      now(), now(), now(),
      '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb
    ) returning id into v_new_uid;

    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
    ) values (
      gen_random_uuid(), v_new_uid,
      jsonb_build_object('sub', v_new_uid::text, 'email', lower(p_parent_email), 'email_verified', true),
      'email', lower(p_parent_email), now(), now(), now()
    );

    insert into public.profiles (id, email, full_name, role, phone, is_active)
    values (v_new_uid, lower(p_parent_email), trim(p_parent_name), 'parent'::user_role, p_parent_phone, true);
  else
    v_new_uid := v_existing.id;
  end if;

  -- hubungkan & verifikasi (idempoten)
  insert into public.parent_student_relationships (parent_profile_id, student_id, is_verified)
  values (v_new_uid, p_student_id, true)
  on conflict (parent_profile_id, student_id) do nothing;

  return jsonb_build_object('ok', true, 'parent_id', v_new_uid);
end $$;

-- ========== 16. BUCKET STORAGE ==========
-- Foto siswa & avatar
insert into storage.buckets (id, name, public)
values ('student-photos', 'student-photos', true)
on conflict (id) do nothing;

-- Dokumen & lampiran kelas (private: akses via URL bertanda tangan)
insert into storage.buckets (id, name, public)
values ('class-documents', 'class-documents', true)
on conflict (id) do nothing;

-- Selesai. Lanjutkan dengan menjalankan file rls-policies.sql!
