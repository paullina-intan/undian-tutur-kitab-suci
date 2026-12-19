// Membaca Google Sheet (yang di-share "Anyone with the link") sebagai CSV.
(function () {
  function parseCSV(text) {
    const rows = [];
    let row = [], cell = "", inQ = false;
    for (let i = 0; i < text.length; i++) {
      const c = text[i];
      if (inQ) {
        if (c === '"') {
          if (text[i + 1] === '"') { cell += '"'; i++; } else inQ = false;
        } else cell += c;
      } else if (c === '"') inQ = true;
      else if (c === ",") { row.push(cell); cell = ""; }
      else if (c === "\n" || c === "\r") {
        if (c === "\r" && text[i + 1] === "\n") i++;
        row.push(cell); rows.push(row); row = []; cell = "";
      } else cell += c;
    }
    if (cell !== "" || row.length) { row.push(cell); rows.push(row); }
    return rows;
  }

  async function fetchSheet(sheetName) {
    const cfg = window.APP_CONFIG;
    const url = "https://docs.google.com/spreadsheets/d/" + cfg.SHEET_ID +
      "/gviz/tq?tqx=out:csv&sheet=" + encodeURIComponent(sheetName);
    const res = await fetch(url, { cache: "no-store" });
    if (!res.ok) throw new Error("Gagal membaca sheet " + sheetName + " (HTTP " + res.status + ")");
    return parseCSV(await res.text());
  }

  const toInt = (v) => {
    const n = parseInt(String(v || "").replace(/[^\d-]/g, ""), 10);
    return Number.isFinite(n) ? n : null;
  };
  const clean = (v) => String(v == null ? "" : v).replace(/\s+/g, " ").trim();

  // Kolom MATERI: NO. CERITA | JUDUL | PERIKOP BACAAN | JUMLAH PESERTA
  async function loadMateri() {
    const rows = await fetchSheet(window.APP_CONFIG.SHEET_MATERI);
    const out = [];
    for (const r of rows) {
      const no = toInt(r[0]);
      const judul = clean(r[1]);
      if (no == null || !judul) continue; // lewati baris judul/kosong
      out.push({ no, judul, perikop: clean(r[2]), kuota: Math.max(toInt(r[3]) || 0, 0) });
    }
    return out;
  }

  // Kolom PESERTA: No. | NAMA PESERTA | LINGKUNGAN
  async function loadPeserta() {
    const rows = await fetchSheet(window.APP_CONFIG.SHEET_PESERTA);
    const out = [];
    for (const r of rows) {
      const no = toInt(r[0]);
      const nama = clean(r[1]);
      if (no == null || !nama) continue;
      out.push({ no, nama, lingkungan: clean(r[2]) });
    }
    return out;
  }

  window.SheetReader = { parseCSV, loadMateri, loadPeserta };
})();
