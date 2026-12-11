/* ============================================================
   WALKELAS — Konfigurasi Supabase
   ------------------------------------------------------------
   CARA MENGISI:
   1. Buat akun gratis di https://supabase.com
   2. Buat project baru, buka menu Settings -> API
   3. Salin "Project URL" ke SUPABASE_URL di bawah
   4. Salin "anon public" key ke SUPABASE_ANON_KEY
   5. JANGAN PERNAH menaruh "service_role" key di file ini!

   Setelah diisi, simpan file ini lalu buka index.html
   lewat browser (atau hosting di GitHub Pages).
   ============================================================ */

const SUPABASE_URL = 'https://jmsmfjujnpbtoayfgtuu.supabase.co/rest/v1/';
const SUPABASE_ANON_KEY = 'sb_publishable_LAZaWSNrwqE-sb4soTdZdA_HbPs3GNm';

/* Jangan ubah baris di bawah ini. */
window.WALKELAS_CONFIG = { SUPABASE_URL, SUPABASE_ANON_KEY };
