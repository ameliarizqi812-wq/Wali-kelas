/* ============================================================
   WALKELAS — app shell (sidebar, guard peran, notifikasi)
   Dimuat di semua halaman dalam (setelah lib.js).
   Halaman boleh menyetel:
     window.PAGE_TITLE  -> judul topbar
     window.PAGE_ROLES  -> array peran yang boleh membuka halaman
   ============================================================ */

window.CONFIG_OK = sbConfigured();

/* ---------- Guard: hanya untuk halaman dalam app ---------- */
(async function initShell() {
  if (!CONFIG_OK) {
    showConfigBanner();
    return;
  }
  const client = sb();
  const { data: { session } } = await client.auth.getSession();
  if (!session) { location.href = 'login.html'; return; }

  // Ambil profil user
  const uid = session.user.id;
  const { data: prof, error } = await client.from('profiles').select('*').eq('id', uid).single();
  if (error || !prof) {
    showFatal('Profil pengguna tidak ditemukan di database. Pastikan file supabase/schema.sql sudah dijalankan dan akun ini dibuat lewat modul yang benar.');
    return;
  }
  if (!prof.role || !prof.is_active) {
    showFatal('Akun Anda belum aktif. Hubungi wali kelas Anda.');
    return;
  }

  // Data tambahan per peran
  let classId = null, className = null, studentId = null, children = [];
  if (prof.role === 'teacher') {
    const { data: cls } = await client.from('classes').select('id, name').eq('homeroom_teacher_id', uid).maybeSingle();
    classId = cls ? cls.id : null;
    className = cls ? cls.name : null;
  } else if (prof.role === 'student') {
    const { data: st } = await client.from('students').select('id, full_name, class_id').eq('user_id', uid).maybeSingle();
    studentId = st ? st.id : null;
    classId = st ? st.class_id : null;
  } else if (prof.role === 'parent') {
    const { data: rels } = await client.from('parent_student_relationships')
      .select('student_id, students(id, full_name, class_id)')
      .eq('parent_profile_id', prof.id);
    children = (rels || []).filter(r => r.students).map(r => ({
      id: r.students.id, name: r.students.full_name, class_id: r.students.class_id
    }));
  }

  window.WK = { profile: prof, classId, className, studentId, children, userId: uid };
  try { sessionStorage.setItem('wk_cache', JSON.stringify({ role: prof.role })); } catch (e) {}

  renderShell();
})();

/* ---------- Cek peran halaman ---------- */
function requireRole(roles, cb) {
  const wait = setInterval(() => {
    if (!window.WK) return;
    clearInterval(wait);
    if (roles && !roles.includes(window.WK.profile.role)) {
      const dash = { teacher: 'dashboard-wali.html', student: 'dashboard-siswa.html', parent: 'dashboard-orangtua.html' }[window.WK.profile.role];
      location.href = dash || 'index.html';
      return;
    }
    cb();
  }, 60);
  setTimeout(() => clearInterval(wait), 8000);
}

/* ---------- Render kerangka halaman ---------- */
const ROLE_LABEL = { teacher: 'Wali Kelas', student: 'Siswa', parent: 'Orang Tua/Wali' };

function navItems(role) {
  const items = {
    teacher: [
      { sec: 'Utama' },
      { ico: '📊', label: 'Dashboard', href: 'dashboard-wali.html' },
      { sec: 'Akademik' },
      { ico: '🎓', label: 'Data Siswa', href: 'siswa.html' },
      { ico: '✅', label: 'Absensi', href: 'absensi.html' },
      { ico: '📝', label: 'Nilai', href: 'nilai.html' },
      { ico: '🗒️', label: 'Catatan Siswa', href: 'catatan-siswa.html' },
      { sec: 'Komunikasi' },
      { ico: '📢', label: 'Pengumuman', href: 'pengumuman.html' },
      { ico: '💬', label: 'Pesan', href: 'pesan.html', badge: 'msgCount' },
      { sec: 'Kelas' },
      { ico: '📅', label: 'Jadwal & Agenda', href: 'jadwal.html' },
      { ico: '🗂️', label: 'Administrasi', href: 'administrasi.html' },
      { ico: '📈', label: 'Laporan', href: 'laporan.html' },
      { sec: 'Akun' },
      { ico: '⚙️', label: 'Profil & Setelan', href: 'profil.html' }
    ],
    student: [
      { sec: 'Utama' },
      { ico: '📊', label: 'Dashboard', href: 'dashboard-siswa.html' },
      { sec: 'Akademik' },
      { ico: '📝', label: 'Nilai Saya', href: 'nilai.html' },
      { ico: '✅', label: 'Kehadiran Saya', href: 'absensi.html' },
      { ico: '🗒️', label: 'Catatan untuk Saya', href: 'catatan-siswa.html' },
      { sec: 'Informasi' },
      { ico: '📢', label: 'Pengumuman', href: 'pengumuman.html' },
      { ico: '📅', label: 'Jadwal & Agenda', href: 'jadwal.html' },
      { sec: 'Akun' },
      { ico: '⚙️', label: 'Profil', href: 'profil.html' }
    ],
    parent: [
      { sec: 'Utama' },
      { ico: '📊', label: 'Dashboard', href: 'dashboard-orangtua.html' },
      { sec: 'Data Anak' },
      { ico: '📝', label: 'Nilai Anak', href: 'nilai.html' },
      { ico: '✅', label: 'Kehadiran Anak', href: 'absensi.html' },
      { ico: '🗒️', label: 'Catatan Anak', href: 'catatan-siswa.html' },
      { sec: 'Informasi' },
      { ico: '📢', label: 'Pengumuman', href: 'pengumuman.html' },
      { ico: '💬', label: 'Pesan Wali Kelas', href: 'pesan.html', badge: 'msgCount' },
      { ico: '📅', label: 'Jadwal & Agenda', href: 'jadwal.html' },
      { sec: 'Akun' },
      { ico: '⚙️', label: 'Profil', href: 'profil.html' }
    ]
  };
  return items[role] || [];
}

function renderShell() {
  const { profile } = window.WK;
  const cur = location.pathname.split('/').pop() || '';
  let navHTML = '';
  navItems(profile.role).forEach(it => {
    if (it.sec) { navHTML += `<div class="nav-section"><div class="sec-label">${it.sec}</div></div><div class="nav-section">`; }
    else {
      const active = cur === it.href ? ' active' : '';
      const badge = it.badge === 'msgCount' ? `<span class="n-badge" id="navMsgBadge" style="display:none">0</span>` : '';
      navHTML += `<a class="nav-link${active}" href="${it.href}"><span class="n-ico">${it.ico}</span>${it.label}${badge}</a>`;
    }
  });

  const clsName = window.WK.className ? ` · ${window.WK.className}` : '';
  const title = window.PAGE_TITLE || document.title.replace('— WALKELAS', '').trim() || 'WALKELAS';

  const shell = `
  <aside class="sidebar" id="sidebar">
    <div class="brand"><span class="logo">🌸</span> WALKELAS</div>
    <div class="nav-section" style="flex:1">${navHTML}</div>
    <div class="nav-section">
      <a class="nav-link" href="#" onclick="doLogout();return false"><span class="n-ico">🚪</span> Keluar</a>
    </div>
  </aside>
  <div class="sidebar-backdrop" id="sbBackdrop" onclick="toggleSidebar(false)"></div>
  <div class="main">
    <header class="topbar">
      <button class="btn-burger" onclick="toggleSidebar()" aria-label="Menu">☰</button>
      <div class="pg-title">${esc(title)}${clsName ? `<span style="color:var(--muted-mauve);font-size:13px">${esc(clsName)}</span>` : ''}</div>
      <div class="tb-right">
        <div style="position:relative">
          <button class="btn-icon notif-btn" onclick="toggleNotifPanel(event)" aria-label="Notifikasi">🔔<span class="n-dot" id="notifDot" style="display:none">0</span></button>
          <div class="notif-panel" id="notifPanel"></div>
        </div>
        <a class="user-chip" href="profil.html">
          <span class="u-ava" id="chipAva">${esc(initials(profile.full_name))}</span>
          <span><span class="u-name">${esc(profile.full_name || '-')}</span><span class="u-role">${ROLE_LABEL[profile.role] || ''}</span></span>
        </a>
      </div>
    </header>
    <main class="content" id="content"></main>
  </div>`;

  document.body.insertAdjacentHTML('afterbegin', shell);
  document.body.classList.add('app-ready');

  // foto profil di chip
  if (profile.avatar_url) {
    document.getElementById('chipAva').innerHTML = `<img src="${esc(profile.avatar_url)}" alt="">`;
  }
  loadNotifBadge();
}

/* ---------- Sidebar mobile ---------- */
function toggleSidebar(force) {
  const sb = document.getElementById('sidebar');
  const bd = document.getElementById('sbBackdrop');
  if (!sb) return;
  const show = force !== undefined ? force : !sb.classList.contains('open');
  sb.classList.toggle('open', show);
  bd.classList.toggle('show', show);
}

/* ---------- Notifikasi ---------- */
async function loadNotifBadge() {
  const client = sb();
  if (!client || !window.WK) return;
  const { count } = await client.from('notifications').select('id', { count: 'exact', head: true })
    .eq('user_id', window.WK.userId).eq('is_read', false);
  const dot = document.getElementById('notifDot');
  if (dot) {
    if (count > 0) { dot.style.display = 'flex'; dot.textContent = count > 9 ? '9+' : count; }
    else dot.style.display = 'none';
  }
  loadMsgBadge();
}

async function loadMsgBadge() {
  const client = sb();
  if (!client || !window.WK) return;
  const role = window.WK.profile.role;
  if (role === 'student') return;
  const col = role === 'teacher' ? 'teacher_id' : 'parent_id';
  const { count } = await client.from('messages').select('id', { count: 'exact', head: true })
    .eq(col, window.WK.userId).eq('is_read', false)
    .neq('sender_id', window.WK.userId);
  const b = document.getElementById('navMsgBadge');
  if (b) {
    if (count > 0) { b.style.display = 'inline-flex'; b.textContent = count > 9 ? '9+' : count; }
    else b.style.display = 'none';
  }
}

async function toggleNotifPanel(ev) {
  ev.stopPropagation();
  const panel = document.getElementById('notifPanel');
  if (panel.classList.contains('open')) { panel.classList.remove('open'); return; }
  panel.classList.add('open');
  panel.innerHTML = '<div style="padding:16px"><div class="spinner" style="width:26px;height:26px;border-width:3px;margin:0 auto"></div></div>';
  const client = sb();
  const { data } = await client.from('notifications')
    .select('id, title, message, type, is_read, created_at')
    .eq('user_id', window.WK.userId).order('created_at', { ascending: false }).limit(8);
  const items = (data || []).map(n => `
    <div class="notif-item ${n.is_read ? '' : 'unread'}">
      <div class="ni-title">${esc(n.title)}</div>
      <div class="ni-msg">${esc(n.message || '')}</div>
      <div class="ni-time">${timeAgo(n.created_at)}</div>
    </div>`).join('');
  panel.innerHTML = `
    <div class="notif-head">
      <b>Notifikasi</b>
      <button class="btn btn-soft btn-sm" onclick="markAllNotifRead()">Tandai dibaca</button>
    </div>
    <div class="notif-list">${items || '<div class="notif-empty">Tidak ada notifikasi.</div>'}</div>`;
}

document.addEventListener('click', (e) => {
  const panel = document.getElementById('notifPanel');
  if (panel && panel.classList.contains('open') && !e.target.closest('.notif-btn') && !e.target.closest('#notifPanel')) {
    panel.classList.remove('open');
  }
});

async function markAllNotifRead() {
  const client = sb();
  await client.from('notifications').update({ is_read: true }).eq('user_id', window.WK.userId).eq('is_read', false);
  toggleNotifPanel({ stopPropagation() {} });
  loadNotifBadge();
  const panel = document.getElementById('notifPanel');
  if (panel) panel.classList.remove('open');
}

/* Buat notifikasi (dipakai modul lain) */
async function notify(userIds, title, message, type = 'info') {
  const client = sb();
  if (!userIds || !userIds.length) return;
  const rows = userIds.map(uid => ({ user_id: uid, title, message, type }));
  await client.from('notifications').insert(rows);
}

/* ---------- Logout ---------- */
async function doLogout() {
  if (!confirm('Keluar dari WALKELAS?')) return;
  try {
    if (sbConfigured()) await sb().auth.signOut();
    sessionStorage.clear();
  } catch (e) {}
  location.href = 'index.html';
}

/* ---------- Banner konfigurasi belum diisi ---------- */
function showConfigBanner() {
  document.body.insertAdjacentHTML('afterbegin', `
    <div style="background:#fff;border-bottom:3px solid var(--dusty-rose);padding:14px 18px;font-size:14px;text-align:center">
      ⚠️ <b>Supabase belum dikonfigurasi.</b> Buka file <code>supabase/config.js</code>, isi
      <code>SUPABASE_URL</code> dan <code>SUPABASE_ANON_KEY</code> dari dashboard Supabase Anda,
      jalankan <code>supabase/schema.sql</code> + <code>supabase/rls-policies.sql</code>, lalu muat ulang halaman.
      Panduan lengkap ada di <b>README.md</b>.
    </div>`);
}

function showFatal(msg) {
  document.body.innerHTML = `
    <div style="min-height:100vh;display:flex;align-items:center;justify-content:center;padding:20px">
      <div class="card" style="max-width:460px;text-align:center">
        <div style="font-size:44px;margin-bottom:12px">🌸</div>
        <h3 style="margin-bottom:10px">WALKELAS</h3>
        <p style="color:var(--muted-mauve);font-size:14px">${esc(msg)}</p>
        <a class="btn btn-primary" style="margin-top:18px" href="login.html">Kembali ke Login</a>
      </div>
    </div>`;
}
