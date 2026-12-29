// Il telefono del giocatore: entra nella stanza col QR code, vede la sua mano, i suoi personaggi e decide da qui.
// Il tavolo resta sullo schermo grande (TV, iPad o computer).
import { creaRete, RADICE, unisci } from './rete.js';

const VERSIONE = '__VERSIONE__';
const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const TIPI = ['nobile', 'religioso', 'commerciale', 'militare', 'speciale'];

let Q = [];
let P = [];
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
let stemma = Math.floor(Math.random() * 8);
try {
  nome = localStorage.getItem('citadels_nome') || '';
  const s = localStorage.getItem('citadels_stemma');
  if (s !== null) stemma = Number(s) % 8;
} catch (e) { /* ok */ }
let v = null;          // stato pubblico
let mia = null;        // la mia parte segreta
let dentro = false;
let sel = [];
let nd = -1;
let inviata = -1;
let errore = '';
let scheda = 'gioca';
let cons = null;
let chiesto = false;
let grande = null;

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, val] of Object.entries(attr || {})) {
    if (val === undefined || val === null || val === false) continue;
    if (k === 'testo') e.textContent = val;
    else if (k === 'tocca') e.addEventListener('click', val);
    else if (k === 'classe') e.className = val;
    else e.setAttribute(k, val === true ? '' : val);
  }
  for (const f of figli || []) if (f) e.appendChild(typeof f === 'string' ? document.createTextNode(f) : f);
  return e;
}
const imgQ = (k) => `img/carte/${Q[k].id}.webp`;
const imgP = (p) => `img/personaggi/${P[p].id}.webp`;
const gett = (p) => `img/gettoni/${P[p].id}.webp`;
const ris = (ic, n) => el('span', { classe: 'ris' }, [el('img', { src: `img/icone/${ic}.png`, alt: '' }), String(n)]);
const stemmaImg = (k, c) => el('img', { classe: c || 'stemma', src: `img/stemmi/${k % 8}.png`, alt: '' });

// ---------------------------------------------------------------- rete
async function entra() {
  errore = '';
  try {
    if (!Q.length) {
      const d = await (await fetch('dati/carte.json?v=' + VERSIONE)).json();
      Q = d.quartieri;
      P = d.personaggi;
    }
    if (!rete) { const r = creaRete(); uid = await r.init(); rete = r; }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = 'La stanza ' + codice + ' non esiste. Controlla il codice sulla TV.'; disegna(); return; }
    try { localStorage.setItem('citadels_nome', nome); localStorage.setItem('citadels_stemma', String(stemma)); } catch (e) { /* ok */ }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.trim().slice(0, 14) || 'Forestiero', volto: stemma });
    dentro = true;
    try { if ('wakeLock' in navigator) await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ }
    rete.on(`${RADICE}/${codice}/game`, (val) => {
      const j = unisci(val);
      if (!j) return;
      let s;
      try { s = JSON.parse(j); } catch (e) { return; }
      if (s.attesa) { v = null; mia = null; nd = -1; inviata = -1; sel = []; cons = null; disegna(); return; }
      v = s;
      mia = (v.mani || {})[uid] || null;
      const p = mia && mia.pend;
      const n = p ? p.nd : -1;
      if (n !== nd) {
        nd = n;
        sel = [];
        cons = null;
        chiesto = false;
        if (p) { scheda = 'gioca'; try { navigator.vibrate?.(60); } catch (e) { /* ok */ } }
      }
      if (mia && mia.cons && p && mia.cons.nd === p.nd && chiesto) cons = mia.cons;
      disegna();
    });
    disegna();
  } catch (e) {
    console.error(e);
    errore = 'Non riesco a collegarmi: ' + (e?.message || e);
    disegna();
  }
}

function invia(sc) {
  const p = mia && mia.pend;
  if (!p || inviata === p.nd) return;
  inviata = p.nd;
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'a', v: JSON.stringify({ nd: p.nd, sc }) });
  disegna();
}
function consiglio() {
  chiesto = true;
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'cons', v: '{}' });
}
function prendiPosto(i) {
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'posto', v: JSON.stringify({ i, nome }) });
}

// ---------------------------------------------------------------- disegno
function disegna() {
  app.innerHTML = '';
  if (grande) { app.appendChild(finestraGrande()); }
  if (!dentro) { app.appendChild(schermataIngresso()); return; }
  if (!v) {
    app.appendChild(el('img', { classe: 'logo', src: 'logo.webp', alt: 'Citadels' }));
    app.appendChild(el('div', { classe: 'foglio' }, [el('h2', { testo: 'Stanza ' + codice }), el('p', { testo: 'Sei al tavolo come ' + nome + '. Si comincia quando chi ospita dà il via sulla TV.' })]));
    return;
  }
  if (!mia) { app.appendChild(schermataPosto()); return; }
  app.appendChild(barra());
  if (scheda === 'gioca') gioca();
  else if (scheda === 'citta') citta();
  else diario();
  app.appendChild(el('div', { classe: 'schede' }, [
    el('button', { classe: scheda === 'gioca' ? 'su' : '', testo: 'Gioca', tocca: () => { scheda = 'gioca'; disegna(); } }),
    el('button', { classe: scheda === 'citta' ? 'su' : '', testo: 'Città', tocca: () => { scheda = 'citta'; disegna(); } }),
    el('button', { classe: scheda === 'diario' ? 'su' : '', testo: 'Diario', tocca: () => { scheda = 'diario'; disegna(); } }),
  ]));
}

function schermataIngresso() {
  const d = el('div');
  d.appendChild(el('img', { classe: 'logo', src: 'logo.webp', alt: 'Citadels' }));
  const f = el('div', { classe: 'foglio' });
  f.appendChild(el('h2', { testo: codice ? 'Stanza ' + codice : 'Entra in una stanza' }));
  if (!codice || q.get('s') === null) {
    const c = el('input', { placeholder: 'Codice di 4 lettere', maxlength: '4', value: codice });
    c.addEventListener('input', () => { codice = c.value.toUpperCase().slice(0, 4); });
    f.appendChild(c);
  }
  f.appendChild(el('h3', { testo: 'Come ti chiami?' }));
  const n = el('input', { placeholder: 'Il tuo nome', maxlength: '14', value: nome });
  n.addEventListener('input', () => { nome = n.value; });
  f.appendChild(n);
  f.appendChild(el('h3', { testo: 'Il tuo stemma' }));
  const s = el('div', { classe: 'stemmi' });
  for (let k = 0; k < 8; k++) s.appendChild(el('img', { classe: k === stemma ? 'su' : '', src: `img/stemmi/${k}.png`, alt: '', tocca: () => { stemma = k; nome = n.value; disegna(); } }));
  f.appendChild(s);
  f.appendChild(el('button', { classe: 'btn', testo: 'Siediti al tavolo', tocca: () => { nome = n.value; if (codice.length === 4) entra(); } }));
  if (errore) f.appendChild(el('p', { classe: 'err', testo: errore }));
  d.appendChild(f);
  return d;
}

function schermataPosto() {
  // la partita è già cominciata: si può prendere il posto di un giocatore IA
  const d = el('div');
  d.appendChild(el('h1', { testo: 'La partita è già cominciata' }));
  const f = el('div', { classe: 'foglio' }, [el('p', { testo: 'Puoi prendere il posto di un giocatore artificiale:' })]);
  v.g.forEach((g, i) => {
    if (g.ia) f.appendChild(el('button', { classe: 'btn chiaro', tocca: () => prendiPosto(i) }, [g.nome]));
  });
  d.appendChild(f);
  return d;
}

function barra() {
  const i = mia.i;
  const g = v.g[i];
  return el('div', { classe: 'barra' }, [
    stemmaImg(g.volto),
    el('span', { classe: 'nome', testo: g.nome + ' · round ' + v.round }),
    v.corona === i ? el('img', { classe: 'stemma', src: 'img/icone/corona.png', alt: 'corona' }) : null,
    ris('oro', g.oro), ris('carta', g.nmano),
  ]);
}

function carta(src, attr) {
  const c = el('div', { classe: 'carta ' + (attr.classe || '') }, [el('img', { src, alt: attr.alt || '' })]);
  if (attr.segno) c.appendChild(el('div', { classe: 'segno', testo: attr.segno }));
  if (attr.dida) c.appendChild(el('div', { classe: 'dida', testo: attr.dida }));
  let timer = null;
  c.addEventListener('touchstart', () => { timer = setTimeout(() => { timer = null; grande = { src, t: attr.alt || '', d: attr.spiega || '' }; disegna(); }, 550); }, { passive: true });
  c.addEventListener('touchend', () => { if (timer) clearTimeout(timer); });
  c.addEventListener('click', () => {
    if (attr.tocca) attr.tocca();
    else { grande = { src, t: attr.alt || '', d: attr.spiega || '' }; disegna(); }
  });
  return c;
}

function finestraGrande() {
  return el('div', { classe: 'grande', tocca: () => { grande = null; disegna(); } }, [
    el('img', { src: grande.src, alt: '' }), grande.d ? el('p', { testo: grande.d }) : null, el('p', { testo: 'Tocca per chiudere' })]);
}

function gioca() {
  const i = mia.i;
  const p = mia.pend;
  if (v.fine) { finale(); return; }
  // i miei personaggi
  if (mia.pers && mia.pers.length) {
    const f = el('div', { classe: 'foglio' }, [el('h3', { testo: mia.pers.length > 1 ? 'I tuoi personaggi' : 'Il tuo personaggio' })]);
    const c = el('div', { classe: 'carte' });
    for (const x of mia.pers) c.appendChild(carta(imgP(x), { classe: 'pers', alt: P[x].nome, spiega: P[x].testo }));
    f.appendChild(c);
    app.appendChild(f);
  }
  if (mia.priv && mia.priv.t) {
    const f = el('div', { classe: 'foglio' }, [el('h3', { testo: mia.priv.t })]);
    const c = el('div', { classe: 'carte' });
    for (const k of mia.priv.q || []) c.appendChild(carta(imgQ(k), { alt: Q[k].nome }));
    if (!(mia.priv.q || []).length) f.appendChild(el('p', { testo: 'Nessuna carta.' }));
    f.appendChild(c);
    app.appendChild(f);
  }
  if (!p || inviata === p.nd) {
    let t = inviata === (p && p.nd) ? 'Mossa inviata...' : 'Aspetta il tuo turno.';
    if (v.chi >= 0 && v.chi !== i && v.g[v.chi]) t = v.g[v.chi].nome + ' ' + v.cosa + '...';
    app.appendChild(el('div', { classe: 'attesa', testo: t }));
    mano(null);
    return;
  }
  const f = el('div', { classe: 'foglio' });
  f.appendChild(el('h2', { testo: p.t }));
  if (p.max > 1) f.appendChild(el('p', { testo: p.min === p.max ? `Scegline ${p.min}` : `Scegline da ${p.min} a ${p.max}` }));
  const consR = cons ? cons.r : [];
  if (cons && cons.t) f.appendChild(el('div', { classe: 'cons', testo: cons.t }));
  const carteDiv = el('div', { classe: 'carte' });
  const bottoni = [];
  const azione = p.scopo === 'azione';
  p.o.forEach((o, k) => {
    if (azione && o.a === 'costr') return;  // si costruisce toccando la carta nella mano
    const no = !!o.no;
    const tocca = no ? null : () => scegli(k, p);
    if (o.p !== undefined && o.p !== null) {
      carteDiv.appendChild(carta(imgP(o.p), { classe: (no ? 'no ' : 'comando ') + (sel.includes(k) ? 'sel ' : '') + (consR.includes(k) ? 'cons' : ''), alt: P[o.p].nome, dida: o.d || '', tocca, spiega: P[o.p].testo }));
    } else if (o.q !== undefined && o.q !== null) {
      carteDiv.appendChild(carta(imgQ(o.q), { classe: (no ? 'no ' : 'comando ') + (sel.includes(k) ? 'sel ' : '') + (consR.includes(k) ? 'cons' : ''), alt: Q[o.q].nome, dida: o.d || '', tocca }));
    } else {
      bottoni.push(el('button', { classe: 'btn ' + (consR.includes(k) ? 'verde' : (o.a === 'fine' ? 'chiaro' : '')), tocca }, [o.t, o.d ? el('small', { testo: o.d }) : null]));
    }
  });
  if (carteDiv.childNodes.length) f.appendChild(carteDiv);
  for (const b of bottoni) f.appendChild(b);
  if (p.max > 1) {
    const ok = el('button', { classe: 'btn verde', tocca: () => { if (sel.length >= p.min) invia(sel.slice()); } }, [`Conferma (${sel.length})`]);
    if (sel.length < p.min) ok.disabled = true;
    f.appendChild(ok);
  }
  f.appendChild(el('button', { classe: 'btn chiaro', tocca: consiglio }, ['Consiglio', el('small', { testo: 'la mossa che farebbe un esperto' })]));
  app.appendChild(f);
  mano(azione ? p : null);
}

function scegli(k, p) {
  if (p.max <= 1) { invia([k]); return; }
  if (sel.includes(k)) sel = sel.filter((x) => x !== k);
  else if (sel.length < p.max) sel.push(k);
  disegna();
}

function mano(p) {
  const L = mia.mano || [];
  const f = el('div', { classe: 'foglio mia' }, [el('h3', { testo: L.length === 1 ? 'La tua mano: 1 carta' : `La tua mano: ${L.length} carte` })]);
  if (p) f.appendChild(el('p', { testo: 'Tocca una carta col bordo d\'oro per costruirla.' }));
  const c = el('div', { classe: 'carte' });
  const consR = cons ? cons.r : [];
  L.forEach((k, h) => {
    let opz = -1;
    if (p) p.o.forEach((o, j) => { if (o.a === 'costr' && o.h === h) opz = j; });
    c.appendChild(carta(imgQ(k), { classe: opz >= 0 ? 'comando ' + (consR.includes(opz) ? 'cons' : '') : '', alt: Q[k].nome, dida: opz >= 0 ? p.o[opz].d : '', tocca: opz >= 0 ? () => invia([opz]) : null, spiega: Q[k].testo }));
  });
  f.appendChild(c);
  app.appendChild(f);
}

function citta() {
  const f = el('div', { classe: 'foglio' }, [el('h2', { testo: 'Le città' })]);
  v.g.forEach((g, i) => {
    const r = el('div', { classe: 'gioc' }, [stemmaImg(g.volto, 'stemma')]);
    const info = el('div', { classe: 'info' }, [
      el('div', { classe: 'n', testo: g.nome + (v.corona === i ? '  (corona)' : '') }),
      el('div', {}, [ris('oro', g.oro), ' ', ris('carta', g.nmano), ` ${g.punti} punti, ${g.visti}/${v.obiettivo} quartieri`]),
    ]);
    const pc = el('div', { classe: 'piccole' });
    for (const c of g.citta) pc.appendChild(el('img', { src: imgQ(c.q), alt: Q[c.q].nome, tocca: () => { grande = { src: imgQ(c.q), d: Q[c.q].testo }; disegna(); } }));
    info.appendChild(pc);
    r.appendChild(info);
    for (const x of g.riv) r.appendChild(el('img', { classe: 'gett', src: gett(x), alt: P[x].nome }));
    f.appendChild(r);
  });
  app.appendChild(f);
  // i personaggi del round
  const t = el('div', { classe: 'foglio' }, [el('h3', { testo: 'Personaggi in gioco' })]);
  const c = el('div', { classe: 'carte' });
  for (const x of v.set) {
    let segno = '';
    if (x.su) segno = 'scartato';
    else if (x.ucciso) segno = 'ucciso';
    else if (x.riv >= 0) segno = v.g[x.riv].nome;
    c.appendChild(carta(gett(x.p), { classe: 'pers', alt: P[x.p].nome, segno, spiega: P[x.p].testo }));
  }
  t.appendChild(c);
  app.appendChild(t);
}

function diario() {
  const f = el('div', { classe: 'foglio log' }, [el('h2', { testo: 'Diario' })]);
  const L = (v.log || []).slice(-60).reverse();
  for (const r of L) f.appendChild(el('p', { classe: r[1].startsWith('—') ? 'r' : '', testo: r[1] }));
  app.appendChild(f);
}

function finale() {
  const f = el('div', { classe: 'foglio' }, [el('h2', { testo: 'Vince ' + v.g[v.classifica[0]].nome + '!' })]);
  const t = el('table', { classe: 'punti' });
  v.classifica.forEach((i, pos) => {
    const pt = v.punti[i];
    t.appendChild(el('tr', {}, [el('td', { testo: String(pos + 1) }), el('td', { testo: v.g[i].nome }), el('td', { classe: 't', testo: String(pt.tot) })]));
  });
  f.appendChild(t);
  f.appendChild(el('p', { testo: 'Il conteggio voce per voce e il replay sono sulla TV.' }));
  app.appendChild(f);
}

disegna();
if (codice.length === 4 && nome) entra();
