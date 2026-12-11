/* ============================================================
   WALKELAS — library inti
   Dependensi: supabase/config.js, CDN supabase-js, CDN Chart.js
   ============================================================ */

/* ---------- Cek konfigurasi Supabase ---------- */
function sbConfigured() {
  const c = window.WALKELAS_CONFIG || {};
  return c.SUPABASE_URL && c.SUPABASE_ANON_KEY &&
    !String(c.SUPABASE_URL).includes('PASTE_') &&
    !String(c.SUPABASE_ANON_KEY).includes('PASTE_');
}

/* ---------- Klien Supabase (singleton) ---------- */
let _sb = null;
function sb() {
  if (_sb) return _sb;
  if (!sbConfigured()) {
    return null;
  }
  _sb = supabase.createClient(window.WALKELAS_CONFIG.SUPABASE_URL, window.WALKELAS_CONFIG.SUPABASE_ANON_KEY);
  return _sb;
}

/* ---------- Toast ---------- */
function toast(msg, type = 'success', title = '') {
  let root = document.getElementById('toast-root');
  if (!root) {
    root = document.createElement('div');
    root.id = 'toast-root';
    document.body.appendChild(root);
  }
  const icons = { success: '✅', error: '⚠️', info: 'ℹ️' };
  const el = document.createElement('div');
  el.className = `toast ${type}`;
  el.innerHTML = `
    <span class="t-ico">${icons[type] || 'ℹ️'}</span>
    <div class="t-msg"><b>${title || (type === 'error' ? 'Gagal' : 'Berhasil')}</b><span>${msg}</span></div>
    <button class="t-close" onclick="this.parentElement.remove()">✕</button>`;
  root.appendChild(el);
  setTimeout(() => el.remove(), type === 'error' ? 7000 : 4200);
}

function toastError(msg) { toast(msg, 'error'); }
function toastInfo(msg) { toast(msg, 'info', 'Info'); }

/* ---------- Modal helper ---------- */
function openModal(id) {
  const m = document.getElementById(id);
  if (m) m.classList.add('open');
  document.body.style.overflow = 'hidden';
}
function closeModal(id) {
  const m = document.getElementById(id);
  if (m) m.classList.remove('open');
  document.body.style.overflow = '';
}
/* Tutup modal saat area gelap diklik */
document.addEventListener('click', (e) => {
  if (e.target.classList && e.target.classList.contains('modal-overlay')) {
    e.target.classList.remove('open');
    document.body.style.overflow = '';
  }
});

/* ---------- Escape HTML (cegah XSS saat menampilkan data) ---------- */
function esc(v) {
  if (v === null || v === undefined) return '';
  return String(v)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#039;');
}

/* ---------- Format tanggal & waktu ---------- */
const BULAN_ID = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
const HARI_ID = ['Minggu','Senin','Selasa','Rabu','Kamis','Jumat','Sabtu'];

function fmtDate(iso) {
  if (!iso) return '-';
  const d = new Date(iso);
  if (isNaN(d)) return '-';
  return `${d.getDate()} ${BULAN_ID[d.getMonth()]} ${d.getFullYear()}`;
}
function fmtDateShort(iso) {
  if (!iso) return '-';
  const d = new Date(iso);
  if (isNaN(d)) return '-';
  return `${String(d.getDate()).padStart(2,'0')}/${String(d.getMonth()+1).padStart(2,'0')}/${d.getFullYear()}`;
}
function fmtDateTime(iso) {
  if (!iso) return '-';
  const d = new Date(iso);
  if (isNaN(d)) return '-';
  return `${fmtDateShort(iso)} ${String(d.getHours()).padStart(2,'0')}:${String(d.getMinutes()).padStart(2,'0')}`;
}
function todayISO() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
}
function timeAgo(iso) {
  if (!iso) return '';
  const diff = (Date.now() - new Date(iso).getTime()) / 1000;
  if (diff < 60) return 'baru saja';
  if (diff < 3600) return Math.floor(diff/60) + ' menit lalu';
  if (diff < 86400) return Math.floor(diff/3600) + ' jam lalu';
  if (diff < 2592000) return Math.floor(diff/86400) + ' hari lalu';
  return fmtDateShort(iso);
}
function greeting() {
  const h = new Date().getHours();
  if (h < 11) return 'Selamat pagi';
  if (h < 15) return 'Selamat siang';
  if (h < 18) return 'Selamat sore';
  return 'Selamat malam';
}
function initials(name) {
  if (!name) return '?';
  return name.trim().split(/\s+/).slice(0, 2).map(w => w[0]).join('').toUpperCase();
}

/* ---------- Upload file ke Supabase Storage ---------- */
async function uploadFile(bucket, folder, file, onDone) {
  const client = sb();
  if (!client) throw new Error('Supabase belum dikonfigurasi.');
  const ext = (file.name.split('.').pop() || 'dat').toLowerCase().replace(/[^a-z0-9]/g, '');
  const safeExt = ['jpg','jpeg','png','webp','gif','pdf','doc','docx','xls','xlsx','csv'].includes(ext) ? ext : 'dat';
  const path = `${folder}/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.${safeExt}`;
  const { error } = await client.storage.from(bucket).upload(path, file, { upsert: false });
  if (error) throw error;
  const { data } = client.storage.from(bucket).getPublicUrl(path);
  if (onDone) onDone(data.publicUrl, path);
  return data.publicUrl;
}

/* ---------- Ekspor CSV (buka di Excel) ---------- */
function exportCSV(filename, rows) {
  if (!rows || !rows.length) { toastInfo('Tidak ada data untuk diekspor.'); return; }
  const csv = rows.map(r => r.map(c => {
    const v = c === null || c === undefined ? '' : String(c);
    return `"${v.replace(/"/g, '""')}"`;
  }).join(';')).join('\r\n');
  const blob = new Blob(['\uFEFF' + csv], { type: 'text/csv;charset=utf-8' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = filename;
  a.click();
  URL.revokeObjectURL(a.href);
  toast('File CSV berhasil diunduh.');
}

/* ---------- Cetak halaman ---------- */
function printPage() { window.print(); }

/* ---------- Konfirmasi hapus ---------- */
function confirmDelete(name, onYes) {
  const m = document.createElement('div');
  m.className = 'modal-overlay open';
  m.innerHTML = `
    <div class="modal" style="max-width:420px">
      <div class="modal-head"><h3>⚠️ Konfirmasi Hapus</h3><button class="btn-icon" onclick="this.closest('.modal-overlay').remove()">✕</button></div>
      <div class="modal-body" style="text-align:center">
        <p style="font-size:14.5px">Yakin ingin menghapus <b>${esc(name)}</b>?<br>Tindakan ini tidak dapat dibatalkan.</p>
      </div>
      <div class="modal-foot" style="justify-content:center">
        <button class="btn btn-outline" id="cDel">Batal</button>
        <button class="btn btn-danger" id="yDel">Ya, Hapus</button>
      </div>
    </div>`;
  document.body.appendChild(m);
  document.body.style.overflow = 'hidden';
  m.querySelector('#cDel').onclick = () => { m.remove(); document.body.style.overflow = ''; };
  m.querySelector('#yDel').onclick = async () => {
    m.querySelector('#yDel').disabled = true;
    try { await onYes(); m.remove(); document.body.style.overflow = ''; }
    catch (e) { m.querySelector('#yDel').disabled = false; toastError(e.message); }
  };
}

/* ---------- Grafik (Chart.js) dengan tema pink ---------- */
const CHART_COLORS = ['#C45D7A', '#D9829B', '#E8A1B1', '#927986', '#5B7DB1', '#E5A84B', '#4CAF7D', '#D05656'];
function makeChart(canvasId, config) {
  if (typeof Chart === 'undefined') return null;
  const cv = document.getElementById(canvasId);
  if (!cv) return null;
  if (cv._chart) cv._chart.destroy();
  const defaults = {
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: { labels: { font: { family: "'Plus Jakarta Sans', sans-serif", size: 11.5 }, color: '#927986', boxRadius: 4 } }
      },
      scales: {
        x: { ticks: { font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 }, color: '#927986' }, grid: { color: '#F8EDF1' } },
        y: { ticks: { font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 }, color: '#927986' }, grid: { color: '#F8EDF1' }, beginAtZero: true }
      }
    }
  };
  const merged = { ...config, ...defaults };
  merged.options = { ...defaults.options, ...(config.options || {}) };
  const c = new Chart(cv, merged);
  cv._chart = c;
  return c;
}

/* ---------- Loading helper ---------- */
function loadingHTML(text = 'Memuat data...') {
  return `<div class="loading-wrap"><div class="spinner"></div><span>${esc(text)}</span></div>`;
}
function emptyHTML(ico, title, desc, actionHTML = '') {
  return `<div class="empty-state"><div class="e-ico">${ico}</div><h4>${esc(title)}</h4><p>${esc(desc)}</p>${actionHTML}</div>`;
}
function skeletonRows(n = 4) {
  let h = '';
  for (let i = 0; i < n; i++) h += `<div class="skeleton" style="height:52px;margin-bottom:10px"></div>`;
  return h;
}

/* ---------- Ambil inisial error Supabase agar mudah dibaca ---------- */
function sbError(e) {
  if (!e) return 'Terjadi kesalahan.';
  const map = {
    'Invalid login credentials': 'Email atau password salah.',
    'Email not confirmed': 'Email belum diverifikasi. Cek kotak masuk email Anda.',
    'User already registered': 'Email sudah terdaftar.',
    'Password should be at least 6 characters': 'Password minimal 6 karakter.',
    'Failed to fetch': 'Koneksi ke server gagal. Periksa koneksi internet dan konfigurasi Supabase.'
  };
  const msg = e.message || String(e);
  for (const k in map) if (msg.includes(k)) return map[k];
  return msg;
}

/* ---------- Kartu grafik wrapper ---------- */
function chartCard(id, height = 260) {
  return `<div class="chart-wrap" style="height:${height}px"><canvas id="${id}"></canvas></div>`;
}
