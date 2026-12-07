// =====================================================
// MajorSpec : ฟังก์ชันที่ใช้ร่วมกันหลายหน้า (detail / favorites / history / results / matching)
// =====================================================
const MS = (() => {
  const esc = t => String(t ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const fmt = n => '฿' + Number(n).toLocaleString('en-US');

  // เรียก PHP แล้วคืน JSON  (ถ้ายังไม่ล็อกอิน -> พากลับหน้า Log In)
  async function api(url, body) {
    const opt = body === undefined ? {} : {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
    };
    let res;
    try { res = await fetch(url, opt); }
    catch (e) { throw new Error('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ตรวจว่าเปิดผ่าน localhost/MajorSpec/ และ XAMPP เปิดอยู่'); }
    if (res.status === 401) { location.href = 'index.html'; throw new Error('not_logged_in'); }
    let data;
    try { data = await res.json(); }
    catch (e) { throw new Error('เซิร์ฟเวอร์ตอบกลับผิดรูปแบบ (ดู error ของ PHP)'); }
    if (!data.ok) throw new Error(data.message || 'เกิดข้อผิดพลาด');
    return data;
  }

  // ดาว 0-3
  const stars = lv => `<span class="ms-stars" aria-label="${lv} จาก 3 ดาว">${'★'.repeat(lv)}<span class="ms-stars-off">${'★'.repeat(3 - lv)}</span></span>`;

  // รูปโน้ตบุ๊ก (ถ้ารูปหาย จะเหลือกรอบสีแบรนด์ + ไอคอน)
  const nbImage = (n, cls = '') => `
    <div class="ms-nbimg ms-nbimg-${esc(String(n.brand).toLowerCase())} ${cls}">
      <svg viewBox="0 0 64 44" aria-hidden="true"><rect x="10" y="4" width="44" height="28" rx="3"/><path d="M4 38h56l-4 4H8z"/></svg>
      ${n.image ? `<img src="images/notebooks/${esc(n.image)}" alt="${esc(n.brand + ' ' + n.model)}" onerror="this.remove()">` : ''}
    </div>`;

  // โลโก้โปรแกรม (ถ้ารูปหาย ใช้ตัวอักษรแรก)
  const pgLogo = p => `<span class="ms-pglogo">${p.image
    ? `<img src="images/programs/${esc(p.image)}" alt="" onerror="this.parentNode.textContent='${esc(String(p.name).charAt(0))}'">`
    : esc(String(p.name).charAt(0))}</span>`;

  const gpuText = n => n.vram_gb ? n.gpu : n.gpu + ' (ออนบอร์ด)';
  const ssdText = gb => gb >= 1024 ? (gb / 1024) + 'TB' : gb + 'GB';
  const specChips = n => `<span>${esc(n.cpu)}</span><span>${esc(gpuText(n))}</span><span>RAM ${n.ram_gb}GB / SSD ${ssdText(n.ssd_gb)}</span>`;

  // "2026-10-12 14:35:00" -> "วันนี้, 14:35 น." / "เมื่อวาน, ..." / "10 ต.ค. 14:35 น."
  const TH_MONTH = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];
  function thaiTime(s) {
    const d = new Date(String(s).replace(' ', 'T'));
    if (isNaN(d)) return esc(s);
    const hm = d.toTimeString().slice(0, 5) + ' น.';
    const today = new Date(); today.setHours(0, 0, 0, 0);
    const day = new Date(d); day.setHours(0, 0, 0, 0);
    const diff = Math.round((today - day) / 86400000);
    if (diff === 0) return 'วันนี้, ' + hm;
    if (diff === 1) return 'เมื่อวาน, ' + hm;
    return d.getDate() + ' ' + TH_MONTH[d.getMonth()] + ' ' + hm;
  }

  // ลิงก์หน้ารายละเอียด (แนบสาขา/ปี ถ้ามี เพื่อคำนวณความเข้ากันได้)
  function detailUrl(nbId, ctx) {
    const q = new URLSearchParams({ nb_id: nbId });
    if (ctx && ctx.major_id && ctx.years) { q.set('major_id', ctx.major_id); q.set('years', [].concat(ctx.years).join(',')); }
    return 'detail.html?' + q;
  }

  // ---------- หน้าต่างบัญชีผู้ใช้งาน (ชื่อ อีเมล + Log Out) ----------
  function openAccount() {
    let box = document.getElementById('msAccountBox');
    if (!box) {
      box = document.createElement('div');
      box.id = 'msAccountBox';
      box.className = 'ms-modal';
      box.innerHTML = `
        <div class="ms-modal-card" role="dialog" aria-modal="true" aria-labelledby="msAccTitle">
          <div class="ms-modal-head">
            <div><h2 id="msAccTitle">บัญชีผู้ใช้งาน</h2><p>บัญชีที่เข้าสู่ระบบอยู่ตอนนี้</p></div>
            <button type="button" class="ms-x" data-close aria-label="ปิด">✕</button>
          </div>
          <div class="ms-account" id="msAccount">กำลังโหลด...</div>
          <button type="button" class="ms-logout" id="msLogout">ออกจากระบบ (Log Out)</button>
        </div>`;
      document.body.appendChild(box);
      box.addEventListener('click', e => { if (e.target === box || e.target.closest('[data-close]')) box.hidden = true; });
      box.querySelector('#msLogout').addEventListener('click', async () => {
        try { await api('logout.php', {}); } catch (e) { /* ไม่เป็นไร */ }
        location.href = 'index.html';
      });
    }
    box.hidden = false;
    api('me.php').then(u => {
      box.querySelector('#msAccount').innerHTML = `
        <span class="ms-avatar">${esc(u.name.charAt(0).toUpperCase())}</span>
        <span><b>${esc(u.name)}</b><br><small>${esc(u.email)}</small></span>`;
    }).catch(() => {});
  }
  document.addEventListener('click', e => { if (e.target.closest('[data-account]')) openAccount(); });

  return { esc, fmt, api, stars, nbImage, pgLogo, gpuText, ssdText, specChips, thaiTime, detailUrl };
})();
