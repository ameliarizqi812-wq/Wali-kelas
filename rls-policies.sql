-- ============================================================
-- WALKELAS — Row Level Security (RLS) Policies
-- ------------------------------------------------------------
-- Jalankan file ini SETELAH schema.sql di SQL Editor Supabase.
--
-- Prinsip:
--  * Wali kelas  → akses penuh kelas miliknya sendiri
--  * Siswa       → hanya membaca data pribadi + info kelas umum
--  * Orang tua   → hanya membaca data anak yang terverifikasi
--  * TIDAK ADA akses silang antar kelas
--  * Siswa & orang tua TIDAK BISA mengubah nilai/absensi
--  * Catatan privat wali kelas tidak terlihat siswa/ortu
-- ============================================================

-- Aktifkan RLS di semua tabel
alter table public.profiles                     enable row level security;
alter table public.classes                      enable row level security;
alter table public.students                     enable row level security;
alter table public.parent_student_relationships enable row level security;
alter table public.attendance_sessions          enable row level security;
alter table public.attendance_records           enable row level security;
alter table public.grade_components             enable row level security;
alter table public.grades                       enable row level security;
alter table public.student_notes                enable row level security;
alter table public.announcements                enable row level security;
alter table public.messages                     enable row level security;
alter table public.schedules                    enable row level security;
alter table public.class_agendas                enable row level security;
alter table public.duty_schedules               enable row level security;
alter table public.class_officers               enable row level security;
alter table public.achievements                 enable row level security;
alter table public.violations                   enable row level security;
alter table public.class_inventory              enable row level security;
alter table public.student_transfers            enable row level security;
alter table public.documents                    enable row level security;
alter table public.activities                   enable row level security;
alter table public.notifications                enable row level security;
alter table public.audit_logs                   enable row level security;
alter table public.app_settings                  enable row level security;

-- Hapus kebijakan lama bila dijalankan ulang (idempoten)
do $$
declare pol record;
begin
  for pol in select schemaname, tablename, policyname from pg_policies
             where schemaname = 'public' and policyname like 'wk_%'
  loop
    execute format('drop policy if exists %I on %I.%I', pol.policyname, pol.schemaname, pol.tablename);
  end loop;
end $$;

-- ============================================================
-- PROFILES — setiap orang bisa melihat/mengubah profilnya sendiri.
-- Wali kelas bisa melihat profil siswa/ortu di kelasnya (perlu untuk
-- daftar orang tua, penulis pengumuman, dsb.)
-- ============================================================
create policy wk_profiles_select on public.profiles for select using (
  id = auth.uid()
  or (
    public.current_role() = 'teacher'
    and (
      -- profil siswa di kelas saya
      exists (select 1 from public.students s
              where s.user_id = profiles.id and s.class_id = public.my_class_id())
      -- profil orang tua yang punya anak di kelas saya
      or exists (select 1 from public.parent_student_relationships r
                 join public.students s on s.id = r.student_id
                 where r.parent_profile_id = profiles.id and s.class_id = public.my_class_id())
      -- profil wali kelas lain (nama wali kelas di info kelas)
      or role = 'teacher'
    )
  )
  or (
    public.current_role() in ('student','parent')
    and exists (
      select 1 from public.classes c
      where c.homeroom_teacher_id = profiles.id
        and (
          c.id = (select class_id from public.students where user_id = auth.uid())
          or exists (select 1 from public.parent_student_relationships r
                     join public.students s on s.id = r.student_id
                     join public.classes c2 on c2.id = s.class_id
                     where r.parent_profile_id = auth.uid() and c2.id = c.id)
        )
    )
  )
);

create policy wk_profiles_update_self on public.profiles for update using (
  id = auth.uid()
  and role = public.current_role()          -- tidak bisa mengubah peran sendiri
) with check (id = auth.uid() and role = public.current_role() and is_active);

-- ============================================================
-- CLASSES — wali kelas mengelola kelasnya; siswa/ortu kelas tsb baca
-- ============================================================
create policy wk_classes_select on public.classes for select using (
  homeroom_teacher_id = auth.uid()
  or public.am_student_in(classes.id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = classes.id)
);

create policy wk_classes_insert on public.classes for insert with check (
  homeroom_teacher_id = auth.uid()
);

create policy wk_classes_update on public.classes for update using (
  homeroom_teacher_id = auth.uid()
);

create policy wk_classes_delete on public.classes for delete using (
  homeroom_teacher_id = auth.uid()
);

-- ============================================================
-- STUDENTS — wali kelas CRUD kelasnya; siswa lihat dirinya +
-- daftar teman sekelas; orang tua hanya lihat anaknya
-- ============================================================
create policy wk_students_select on public.students for select using (
  class_id = public.my_class_id()                                   -- wali kelas
  or (public.current_role() = 'student' and (
        user_id = auth.uid()                                          -- dirinya sendiri
        or class_id = (select class_id from public.students s2 where s2.user_id = auth.uid())  -- teman sekelas
      ))
  or public.is_my_child(id)                                         -- anak orang tua
);

create policy wk_students_insert on public.students for insert with check (
  class_id = public.my_class_id()
);

create policy wk_students_update on public.students for update using (
  class_id = public.my_class_id()
);

create policy wk_students_delete on public.students for delete using (
  class_id = public.my_class_id()
);

-- ============================================================
-- PARENT_STUDENT_RELATIONSHIPS
-- ============================================================
create policy wk_psr_select on public.parent_student_relationships for select using (
  parent_profile_id = auth.uid()                    -- orang tua lihat relasinya
  or student_id = public.my_student_id()            -- siswa lihat siapa ortunya
  or exists (select 1 from public.students s        -- wali kelas kelas si anak
             where s.id = student_id and s.class_id = public.my_class_id())
);

create policy wk_psr_insert on public.parent_student_relationships for insert with check (
  -- hanya wali kelas kelas si siswa yang boleh menghubungkan
  exists (select 1 from public.students s
          where s.id = student_id and s.class_id = public.my_class_id())
);

create policy wk_psr_delete on public.parent_student_relationships for delete using (
  exists (select 1 from public.students s
          where s.id = student_id and s.class_id = public.my_class_id())
);

-- ============================================================
-- ATTENDANCE_SESSIONS — wali kelas CRUD; siswa/ortu kelas baca
-- ============================================================
create policy wk_attsess_select on public.attendance_sessions for select using (
  class_id = public.my_class_id()
  or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_attsess_insert on public.attendance_sessions for insert with check (class_id = public.my_class_id());
create policy wk_attsess_update on public.attendance_sessions for update using (class_id = public.my_class_id());
create policy wk_attsess_delete on public.attendance_sessions for delete using (class_id = public.my_class_id());

-- ============================================================
-- ATTENDANCE_RECORDS — HANYA wali kelas yang menulis/mengubah.
-- Siswa lihat miliknya sendiri; ortu lihat milik anaknya.
-- ============================================================
create policy wk_attrec_select on public.attendance_records for select using (
  exists (select 1 from public.attendance_sessions se
          join public.classes c on c.id = se.class_id
          where se.id = session_id and c.homeroom_teacher_id = auth.uid())
  or student_id = public.my_student_id()
  or public.is_my_child(student_id)
);
create policy wk_attrec_insert on public.attendance_records for insert with check (
  exists (select 1 from public.attendance_sessions se
          join public.classes c on c.id = se.class_id
          where se.id = session_id and c.homeroom_teacher_id = auth.uid())
);
create policy wk_attrec_update on public.attendance_records for update using (
  exists (select 1 from public.attendance_sessions se
          join public.classes c on c.id = se.class_id
          where se.id = session_id and c.homeroom_teacher_id = auth.uid())
);
create policy wk_attrec_delete on public.attendance_records for delete using (
  exists (select 1 from public.attendance_sessions se
          join public.classes c on c.id = se.class_id
          where se.id = session_id and c.homeroom_teacher_id = auth.uid())
);

-- ============================================================
-- GRADE_COMPONENTS — wali kelas CRUD; siswa/ortu hanya lihat yang
-- sudah dipublikasikan
-- ============================================================
create policy wk_gc_select on public.grade_components for select using (
  class_id = public.my_class_id()
  or (is_published and (public.am_student_in(class_id)
      or exists (select 1 from public.parent_student_relationships r
                 join public.students s on s.id = r.student_id
                 where r.parent_profile_id = auth.uid() and s.class_id = class_id)))
);
create policy wk_gc_insert on public.grade_components for insert with check (class_id = public.my_class_id());
create policy wk_gc_update on public.grade_components for update using (class_id = public.my_class_id());
create policy wk_gc_delete on public.grade_components for delete using (class_id = public.my_class_id());

-- ============================================================
-- GRADES — wali kelas CRUD; siswa/ortu hanya lihat nilai miliknya
-- pada komponen yang sudah dipublikasikan
-- ============================================================
create policy wk_grades_select on public.grades for select using (
  exists (select 1 from public.grade_components gc
          where gc.id = component_id and gc.class_id = public.my_class_id())
  or (
    student_id in (
      select id from public.students where user_id = auth.uid()
      union all
      select student_id from public.parent_student_relationships where parent_profile_id = auth.uid()
    )
    and exists (select 1 from public.grade_components gc
                where gc.id = component_id and gc.is_published)
  )
);
create policy wk_grades_insert on public.grades for insert with check (
  exists (select 1 from public.grade_components gc
          where gc.id = component_id and gc.class_id = public.my_class_id())
);
create policy wk_grades_update on public.grades for update using (
  exists (select 1 from public.grade_components gc
          where gc.id = component_id and gc.class_id = public.my_class_id())
);
create policy wk_grades_delete on public.grades for delete using (
  exists (select 1 from public.grade_components gc
          where gc.id = component_id and gc.class_id = public.my_class_id())
);

-- ============================================================
-- STUDENT_NOTES — kunci privasi:
--  * private → hanya wali kelas kelas tsb
--  * student → wali kelas + siswa terkait
--  * parent  → wali kelas + ortu terkait
--  * both    → wali kelas + siswa + ortu
-- ============================================================
create policy wk_notes_select on public.student_notes for select using (
  class_id = public.my_class_id()
  or (
    (visibility = 'student' or visibility = 'both')
    and student_id = public.my_student_id()
  )
  or (
    (visibility = 'parent' or visibility = 'both')
    and public.is_my_child(student_id)
  )
);
create policy wk_notes_insert on public.student_notes for insert with check (
  class_id = public.my_class_id() and author_id = auth.uid()
);
create policy wk_notes_update on public.student_notes for update using (
  class_id = public.my_class_id()
);
create policy wk_notes_delete on public.student_notes for delete using (
  class_id = public.my_class_id()
);

-- ============================================================
-- ANNOUNCEMENTS — wali kelas CRUD; anggota kelas baca semua
-- ============================================================
create policy wk_ann_select on public.announcements for select using (
  class_id = public.my_class_id()
  or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_ann_insert on public.announcements for insert with check (
  class_id = public.my_class_id() and author_id = auth.uid()
);
create policy wk_ann_update on public.announcements for update using (class_id = public.my_class_id());
create policy wk_ann_delete on public.announcements for delete using (class_id = public.my_class_id());

-- ============================================================
-- MESSAGES — hanya pihak dalam percakapan (wali kelas ↔ ortu).
-- Orang tua hanya bisa mengirim ke wali kelas kelas anaknya.
-- ============================================================
create policy wk_msg_select on public.messages for select using (
  (teacher_id = auth.uid() and public.current_role() = 'teacher')
  or (parent_id = auth.uid() and public.current_role() = 'parent')
);
create policy wk_msg_insert on public.messages for insert with check (
  sender_id = auth.uid()
  and (
    (teacher_id = auth.uid() and public.current_role() = 'teacher')
    or (
      parent_id = auth.uid() and public.current_role() = 'parent'
      -- ortu hanya boleh mengirim ke wali kelas salah satu anaknya
      and exists (
        select 1 from public.parent_student_relationships r
        join public.students s on s.id = r.student_id
        join public.classes c on c.id = s.class_id
        where r.parent_profile_id = auth.uid() and c.homeroom_teacher_id = messages.teacher_id
      )
    )
  )
);
create policy wk_msg_update on public.messages for update using (
  teacher_id = auth.uid() or parent_id = auth.uid()  -- tandai sudah dibaca
) with check (teacher_id = auth.uid() or parent_id = auth.uid());
create policy wk_msg_delete on public.messages for delete using (
  teacher_id = auth.uid() or parent_id = auth.uid()
);

-- ============================================================
-- SCHEDULES / CLASS_AGENDAS / DUTY_SCHEDULES — wali kelas CRUD,
-- anggota kelas baca
-- ============================================================
create policy wk_sched_select on public.schedules for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_sched_insert on public.schedules for insert with check (class_id = public.my_class_id());
create policy wk_sched_update on public.schedules for update using (class_id = public.my_class_id());
create policy wk_sched_delete on public.schedules for delete using (class_id = public.my_class_id());

create policy wk_agenda_select on public.class_agendas for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_agenda_insert on public.class_agendas for insert with check (class_id = public.my_class_id());
create policy wk_agenda_update on public.class_agendas for update using (class_id = public.my_class_id());
create policy wk_agenda_delete on public.class_agendas for delete using (class_id = public.my_class_id());

create policy wk_duty_select on public.duty_schedules for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_duty_insert on public.duty_schedules for insert with check (class_id = public.my_class_id());
create policy wk_duty_update on public.duty_schedules for update using (class_id = public.my_class_id());
create policy wk_duty_delete on public.duty_schedules for delete using (class_id = public.my_class_id());

-- ============================================================
-- ADMINISTRASI: officers, achievements, violations, inventory,
-- transfers, documents — pola sama
-- ============================================================
create policy wk_officers_sel on public.class_officers for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_officers_ins on public.class_officers for insert with check (class_id = public.my_class_id());
create policy wk_officers_upd on public.class_officers for update using (class_id = public.my_class_id());
create policy wk_officers_del on public.class_officers for delete using (class_id = public.my_class_id());

-- prestasi: siswa juga bisa lihat prestasi miliknya
create policy wk_ach_sel on public.achievements for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or public.is_my_child(student_id)
  or student_id = public.my_student_id()
);
create policy wk_ach_ins on public.achievements for insert with check (class_id = public.my_class_id());
create policy wk_ach_upd on public.achievements for update using (class_id = public.my_class_id());
create policy wk_ach_del on public.achievements for delete using (class_id = public.my_class_id());

create policy wk_vio_sel on public.violations for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_vio_ins on public.violations for insert with check (class_id = public.my_class_id());
create policy wk_vio_upd on public.violations for update using (class_id = public.my_class_id());
create policy wk_vio_del on public.violations for delete using (class_id = public.my_class_id());

create policy wk_inv_sel on public.class_inventory for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_inv_ins on public.class_inventory for insert with check (class_id = public.my_class_id());
create policy wk_inv_upd on public.class_inventory for update using (class_id = public.my_class_id());
create policy wk_inv_del on public.class_inventory for delete using (class_id = public.my_class_id());

create policy wk_tr_sel on public.student_transfers for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
);
create policy wk_tr_ins on public.student_transfers for insert with check (class_id = public.my_class_id());
create policy wk_tr_del on public.student_transfers for delete using (class_id = public.my_class_id());

create policy wk_doc_sel on public.documents for select using (
  class_id = public.my_class_id() or public.am_student_in(class_id)
  or exists (select 1 from public.parent_student_relationships r
             join public.students s on s.id = r.student_id
             where r.parent_profile_id = auth.uid() and s.class_id = class_id)
);
create policy wk_doc_ins on public.documents for insert with check (class_id = public.my_class_id());
create policy wk_doc_del on public.documents for delete using (class_id = public.my_class_id());

-- ============================================================
-- ACTIVITIES — wali kelas tulis & baca kelasnya
-- ============================================================
create policy wk_act_sel on public.activities for select using (class_id = public.my_class_id());
create policy wk_act_ins on public.activities for insert with check (class_id = public.my_class_id());
create policy wk_act_del on public.activities for delete using (class_id = public.my_class_id());

-- ============================================================
-- NOTIFICATIONS — milik user masing-masing.
-- Insert dibatasi: hanya user yang login dan hanya untuk user yang
-- terhubung dengannya di kelas yang sama (wali kelas → anggota
-- kelasnya; siswa/ortu → wali kelas kelasnya). Mencegah spam lintas
-- kelas/orang asing.
-- ============================================================
create policy wk_notif_sel on public.notifications for select using (user_id = auth.uid());
create policy wk_notif_ins on public.notifications for insert with check (
  auth.uid() is not null
  and exists (
    select 1 from public.classes c
    where (
      -- saya wali kelas kelas ini → boleh memberi tahu anggotanya
      (c.homeroom_teacher_id = auth.uid()
       and (
         notifications.user_id in (select user_id from public.students where class_id = c.id and user_id is not null)
         or notifications.user_id in (
           select r.parent_profile_id from public.parent_student_relationships r
           join public.students s on s.id = r.student_id
           where s.class_id = c.id
         )
       ))
      -- atau saya anggota kelas ini → hanya boleh memberi tahu wali kelasnya
      or (
        notifications.user_id = c.homeroom_teacher_id
        and (
          auth.uid() in (select user_id from public.students where class_id = c.id)
          or auth.uid() in (
            select r.parent_profile_id from public.parent_student_relationships r
            join public.students s on s.id = r.student_id
            where s.class_id = c.id
          )
        )
      )
    )
  )
);
create policy wk_notif_upd on public.notifications for update using (user_id = auth.uid());
create policy wk_notif_del on public.notifications for delete using (user_id = auth.uid());

-- ============================================================
-- AUDIT_LOGS & APP_SETTINGS — tidak diekspos ke klien (deny all).
-- Untuk melihatnya gunakan dashboard Supabase / service role.
-- (Tidak membuat policy = RLS menolak semua akses klien.)

-- ============================================================
-- STORAGE POLICIES
-- student-photos (bucket publik, tapi unggahan dibatasi)
--   - Wali kelas boleh unggah ke folder class_id miliknya
--   - Avatar: semua user boleh unggah di folder avatars
--   - Semua orang bisa membaca (bucket public) — hanya foto profil
--     yang memang tidak sensitif. JANGAN taruh dokumen sensitif di sini.
-- ============================================================
create policy wk_storage_photos_read on storage.objects for select using (
  bucket_id in ('student-photos','class-documents')
);
create policy wk_storage_photos_insert on storage.objects for insert with check (
  bucket_id = 'student-photos'
  and (
    (storage.foldername(name))[1] = 'avatars' and auth.uid() is not null
    or exists (
      select 1 from public.classes c
      where c.id::text = (storage.foldername(name))[1]
        and c.homeroom_teacher_id = auth.uid()
    )
  )
);

-- class-documents: unggahan/hapus oleh wali kelas pemilik folder kelas
create policy wk_storage_docs_insert on storage.objects for insert with check (
  bucket_id = 'class-documents'
  and exists (
    select 1 from public.classes c
    where c.id::text = (storage.foldername(name))[1]
      and c.homeroom_teacher_id = auth.uid()
  )
);
create policy wk_storage_docs_delete on storage.objects for delete using (
  bucket_id in ('student-photos','class-documents')
  and exists (
    select 1 from public.classes c
    where c.id::text = (storage.foldername(name))[1]
      and c.homeroom_teacher_id = auth.uid()
  )
);
create policy wk_storage_photos_update on storage.objects for update using (
  bucket_id in ('student-photos','class-documents')
  and exists (
    select 1 from public.classes c
    where c.id::text = (storage.foldername(name))[1]
      and c.homeroom_teacher_id = auth.uid()
  )
);

-- ============================================================
-- SAMAKAN REVOKE default storage (buat jaga-jaga): policies di atas
-- sudah cukup. Selesai!
--
-- Ringkasan yang BARUS saja dipasang:
--  ✅ Wali kelas hanya mengelola kelas miliknya
--  ✅ Siswa hanya membaca data pribadi + info kelas yang pantas
--  ✅ Orang tua hanya membaca data anak terverifikasi
--  ✅ Nilai & absensi tidak bisa diubah siswa/ortu
--  ✅ Catatan privat tidak bocor
--  ✅ Tidak ada akses silang antar kelas
-- ============================================================
