// Il telefono di una squadra: entra nella stanza con il QR code e prende le decisioni da qui
// (dadi, comandi, spazi sulla mini-mappa delle tessere originali). Il tavolo resta sullo schermo grande.
import { creaRete, RADICE, unisci } from './rete.js';
import { sbloccaAudio, suona } from './suoni.js';

const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const COLORI = { azzurro: [115, 195, 214], bianco: [210, 209, 206], arancio: [247, 139, 30], verde: [4, 150, 135] };
const TAGLIE = { S: 'Piccola', M: 'Media', L: 'Grande' };
const PERICOLI = { fango: 'Fango', olio: 'Olio', strada: 'Strada', relitto: 'Relitto', mina: 'Mina', verme: 'Verme', terremoto: 'Terremoto',
  fuoco: 'Fuoco', rampa: 'Rampa', trappola: 'Fossa', vetro: 'Vetro' };

let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
try { nome = localStorage.getItem('tr_nome') || ''; } catch (e) { /* ok */ }
let dati = null;        // {v: vista, posti, tavolo}
let mio = -1;
let inviata = -1;
let errore = '';
let toccavaAMe = false;
const immagini = {};

function rgb(c, f = 1) { const x = COLORI[c] || [200, 200, 200]; return `rgb(${Math.round(x[0] * f)},${Math.round(x[1] * f)},${Math.round(x[2] * f)})`; }
function esc(s) { return String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])); }
function img(src) {
  if (!immagini[src]) { const i = new Image(); i.onload = () => disegnaMappa(); i.src = src; immagini[src] = i; }
  return immagini[src];
}

function carta(c, col, usato, alto) {
  return `<img class="carta-ted${usato ? ' usato' : ''}" style="height:${alto || 54}px" src="img/tedesche/${col}_${c}.webp" alt="carta ${c}">`;
}
function dadoOCarta(d, col, alto) { return d.c !== undefined ? carta(d.c, col, d.u, alto) : dado(d.v, col, d.u); }

function dado(v, col, usato) {
  const P = { 1: [5], 2: [1, 9], 3: [1, 5, 9], 4: [1, 3, 7, 9], 5: [1, 3, 5, 7, 9], 6: [1, 3, 4, 6, 7, 9] };
  const scuro = col === 'bianco' || col === 'azzurro';
  let h = `<div class="dado${usato ? ' usato' : ''}" style="background:${rgb(col)}">`;
  for (let i = 1; i <= 9; i++) h += `<i style="background:${(P[Math.min(6, v)] || []).includes(i) ? (scuro ? '#111' : '#fff') : 'transparent'}"></i>`;
  return h + '</div>';
}

// ------------------------------------------------------------------ entrata
function schermataEntra() {
  app.innerHTML = `<h1>THUNDER ROAD</h1><p class="sotto">Il tuo volante: da qui scegli dadi, comandi e strada.</p>
    <div class="box"><label>Codice della stanza</label><input class="codice" id="cod" maxlength="4" value="${esc(codice)}">
    <label style="margin-top:10px">Il tuo nome</label><input id="nom" maxlength="16" value="${esc(nome)}">
    <div style="height:12px"></div><button class="verde" id="vai">Entra</button><p class="errore">${esc(errore)}</p></div>`;
  document.getElementById('vai').onclick = () => {
    codice = document.getElementById('cod').value.trim().toUpperCase();
    nome = document.getElementById('nom').value.trim() || 'Pilota';
    try { localStorage.setItem('tr_nome', nome); } catch (e) { /* ok */ }
    sbloccaAudio();
    entra();
  };
}

async function entra() {
  if (codice.length !== 4) { errore = 'Il codice ha 4 lettere.'; schermataEntra(); return; }
  app.innerHTML = '<h1>THUNDER ROAD</h1><p class="sotto">Collegamento...</p>';
  try {
    rete = creaRete();
    uid = await rete.init();
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = `La stanza ${codice} non esiste.`; schermataEntra(); return; }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.slice(0, 16) });
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) { attesa(); return; }
      try { dati = JSON.parse(j); } catch (e) { return; }
      mio = -1;
      for (const [k, u] of Object.entries(dati.posti || {})) if (u === uid) mio = Number(k);
      mostra();
    });
    attesa();
  } catch (e) {
    errore = 'Errore di collegamento: ' + (e?.message || e);
    schermataEntra();
  }
}

function attesa() {
  if (dati) return;
  app.innerHTML = `<h1>THUNDER ROAD</h1><div class="box"><h2>Stanza ${esc(codice)}</h2>
    <p class="aiuto">Sei dentro, ${esc(nome)}! Aspetta che chi ospita faccia partire la corsa: le tue decisioni compariranno qui.</p></div>`;
}

// ------------------------------------------------------------------ partita
function mostra() {
  const v = dati.v;
  const a = v.attesa;
  if (mio < 0) {
    app.innerHTML = `<h1>THUNDER ROAD</h1><div class="box"><p class="aiuto">La corsa è partita, ma non hai un posto: guardala sullo schermo grande.</p></div>`;
    return;
  }
  const g = v.giocatori[mio];
  const tocca = a && a.g === mio;
  if (tocca && !toccavaAMe) { suona('tocca'); try { navigator.vibrate?.(200); } catch (e) { /* ok */ } }
  toccavaAMe = tocca;
  let h = `<div class="box${tocca ? ' tocca' : ''}"><div class="testa"><div class="col" style="background:${rgb(g.colore)}"></div><div class="chi">
    <div class="nome">${esc(g.nome)}</div><div class="info">Round ${v.round} - dado strada ${v.strada}${g.fuori ? ' - FUORI CORSA' : ''}${g.capo ? ' - caposquadra' : ''}${g.gettoni ? ' - gettoni ' + g.gettoni : ''}</div></div></div>
    <div class="dadi" style="margin-top:8px">${g.dadi.map((d) => dadoOCarta(d, g.colore)).join('')}<span class="info" style="margin-left:auto">turni ${g.turni}/3${g.comando_usato ? ' - comando usato' : ''}</span></div>
    <div class="plance" style="margin-top:8px">${g.veicoli.map((x) => plancia(x, g.colore)).join('')}</div></div>`;
  if (v.fase === 'fine') {
    h += `<div class="box tocca"><h2>Fine della corsa</h2><p class="domanda">${esc(v.fine)}</p></div>`;
  } else if (tocca) {
    h += `<div class="box tocca"><div class="domanda">${esc(a.testo)}</div>`;
    const spaziali = ['passo', 'elicottero', 'spazio', 'spargi', 'sbircia'].includes(a.tipo);
    if (spaziali) h += '<canvas id="mappa"></canvas><p class="aiuto">Tocca uno spazio evidenziato (verde libero, giallo attenzione, rosso eliminata).</p>';
    h += '<div class="opzioni">';
    a.opzioni.forEach((o, i) => {
      if (a.tipo === 'elicottero') return;
      const tx = String(o.testo || '');
      const cls = tx.includes('eliminata') ? 'rosso' : (o.si === false || tx.startsWith('No') || tx.startsWith('Nessun') || tx === 'Niente' || o.w === -1 ? 'grigio' : '');
      const d = (o.val && (a.tipo === 'assegna' || a.tipo === 'comando')) ? `<span class="d">${(o.d >= 0 && g.dadi[o.d] && g.dadi[o.d].c !== undefined) ? carta(g.dadi[o.d].c, g.colore, false, 64) : dado(o.val, g.colore, false)}</span>` : '';
      h += `<button class="${cls}" data-i="${i}" ${inviata === a.compito ? 'disabled' : ''}>${d}<span>${esc(tx)}</span></button>`;
    });
    h += '</div></div>';
  } else if (a) {
    const chi = v.giocatori[a.g];
    h += `<div class="box"><p class="domanda">Tocca a ${esc(chi.nome)}...</p><p class="aiuto">${esc(a.testo)}</p></div>`;
  }
  h += `<div class="box"><h2>Cronaca</h2><div class="registro">${(v.registro || []).slice().reverse().map((t) => `<p>${esc(t)}</p>`).join('')}</div></div>`;
  app.innerHTML = h;
  for (const b of app.querySelectorAll('button[data-i]')) b.onclick = () => invia(Number(b.dataset.i));
  if (tocca) disegnaMappa();
}

function plancia(x, col) {
  const stato = x.stato === 'ko' ? 'FUORI USO' : (x.stato === 'elim' ? 'ELIMINATA' : '');
  return `<div class="plancia"><img src="img/carte/plancia_${col}_${x.taglia}.webp" style="${x.stato !== 'ok' ? 'filter:grayscale(.8) brightness(.6)' : (x.mosso ? 'filter:brightness(.75)' : '')}">
    ${stato ? `<div class="tag">${stato}</div>` : ''}${x.danni.length ? `<div class="danni">danni ${x.danni.length}</div>` : ''}
    ${x.fuoco ? '<img class="fuoco" src="img/carte/gettone_fuoco.webp">' : ''}</div>`;
}

function invia(i) {
  const a = dati?.v?.attesa;
  if (!a || a.g !== mio || inviata === a.compito) return;
  inviata = a.compito;
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'scelta', v: JSON.stringify({ i, c: a.compito }) });
  suona('nero');
  for (const b of app.querySelectorAll('button[data-i]')) b.disabled = true;
}

// ------------------------------------------------------------------ mini-mappa con le tessere originali
let celle = [];
function centro(r, c) { const x0 = r % 2 === 0 ? 20 : 117; return [x0 + 122 + 245 * c, 235 + 227.5 * r + 113.75]; }
function disegnaMappa() {
  const cv = document.getElementById('mappa');
  if (!cv || !dati) return;
  const t = dati.tavolo;
  const a = dati.v.attesa;
  const W = 2100 + 1960 * (t.tessere.length - 1);
  const H = 1600;
  const sc = cv.clientWidth * (window.devicePixelRatio || 1) / W;
  cv.width = Math.round(W * sc);
  cv.height = Math.round(H * sc * 0.92);
  const ctx = cv.getContext('2d');
  ctx.save();
  ctx.scale(sc, sc);
  ctx.translate(0, -110);
  t.tessere.forEach((id, i) => {
    const im = img(`img/tessere/${id}.webp`);
    if (im.complete && im.naturalWidth) ctx.drawImage(im, i * 1960, 0, 2100, 1600);
  });
  const pos = (k) => { const tt = Math.floor(k / 100) - t.base; const r = Math.floor((k % 100) / 10); const c = k % 10; const [x, y] = centro(r, c); return [tt * 1960 + x, y]; };
  // pericoli
  for (const [k, p] of Object.entries(t.pericoli)) {
    const [x, y] = pos(Number(k));
    ctx.fillStyle = p ? '#ffd75a' : '#c8261a';
    ctx.fillRect(x - 80, y - 60, 160, 120);
    ctx.fillStyle = '#111';
    ctx.font = 'bold 54px Barlow';
    ctx.textAlign = 'center';
    ctx.fillText(p ? (PERICOLI[p] || p).slice(0, 6) : '?', x, y + 18);
  }
  // veicoli
  for (const [id, gi, tg, k, st, fu] of t.veicoli) {
    if (k < 0) continue;
    const [x, y] = pos(k);
    ctx.beginPath();
    ctx.arc(x, y, 78, 0, Math.PI * 2);
    ctx.fillStyle = gi < 0 ? '#3a3330' : rgb(t.colori[gi], st === 'ok' ? 1 : 0.5);
    ctx.fill();
    ctx.lineWidth = 10;
    ctx.strokeStyle = fu ? '#ff6a00' : '#111';
    ctx.stroke();
    ctx.fillStyle = gi >= 0 && (t.colori[gi] === 'bianco' || t.colori[gi] === 'azzurro') ? '#111' : '#fff';
    ctx.font = 'bold 80px Barlow';
    ctx.textAlign = 'center';
    ctx.fillText(gi < 0 ? 'R' : tg === 'S' ? 'P' : tg === 'M' ? 'M' : 'G', x, y + 28);
  }
  t.elicotteri.forEach((k, gi) => {
    if (k < 0) return;
    const [x, y] = pos(k);
    ctx.strokeStyle = rgb(t.colori[gi]);
    ctx.lineWidth = 18;
    ctx.beginPath(); ctx.moveTo(x - 100, y - 100); ctx.lineTo(x + 100, y + 100); ctx.moveTo(x + 100, y - 100); ctx.lineTo(x - 100, y + 100); ctx.stroke();
  });
  // opzioni
  celle = [];
  if (a) {
    a.opzioni.forEach((o, i) => {
      if (o.k === undefined || o.k < 0) return;
      const tt = Math.floor(o.k / 100) - t.base;
      if (tt < 0 || tt >= t.tessere.length) return;
      const [x, y] = pos(o.k);
      const tx = String(o.testo || '');
      const col = tx.includes('eliminata') ? '255,40,30' : (/pericolo|scontro|fango|fuoco|rampa|melma/.test(tx) ? '255,210,40' : '60,255,100');
      ctx.fillStyle = `rgba(${col},.45)`;
      ctx.strokeStyle = `rgb(${col})`;
      ctx.lineWidth = 12;
      ctx.beginPath();
      ctx.moveTo(x - 122, y - 108); ctx.lineTo(x + 98, y - 108); ctx.lineTo(x + 124, y); ctx.lineTo(x + 98, y + 108); ctx.lineTo(x - 122, y + 108); ctx.lineTo(x - 96, y);
      ctx.closePath(); ctx.fill(); ctx.stroke();
      celle.push([x, y - 110, i]);
    });
  }
  ctx.restore();
  cv.onclick = (ev) => {
    const r = cv.getBoundingClientRect();
    const px = (ev.clientX - r.left) / r.width * W;
    const py = (ev.clientY - r.top) / r.height * (H * 0.92);
    let best = -1, dmin = 200;
    for (const [x, y, i] of celle) { const d = Math.hypot(x - px, y - py); if (d < dmin) { dmin = d; best = i; } }
    if (best >= 0) invia(best);
  };
}
window.addEventListener('resize', () => disegnaMappa());

if (codice) { if (nome) entra(); else schermataEntra(); } else schermataEntra();
