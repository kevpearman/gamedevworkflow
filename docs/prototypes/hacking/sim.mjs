// Automatic players, to check that boards are fair and how long a hack lasts.
//   node docs/prototypes/hacking/sim.mjs [boards per row] [level 1-5]
import './engine.js';
const { LEVELS, STARTER, CARDS, create, moves, play, redraw, tick, leave } = Hack;
const N = Number(process.argv[2] || 1000);
const ONLY = Number(process.argv[3] || 0);
const PLAYERS = { quick: 1.1, average: 1.6, slow: 2.3 };   // seconds to choose a card
const FOUND = ['zigzag', 'crawl', 'longhaul', 'overload'];

// Fewest cards from every cell to a port, for someone who can see the route but
// doesn't know what they'll draw next. Cached per board, since walls rarely change.
const STEPS = ['push', 'slip', 'climb', 'spike'].flatMap(id => CARDS[id].path.some(p => p[1]) ? [[id, 1], [id, -1]] : [[id, 1]]);
function cardsTo(s, port) {
  const sig = port.x + ',' + port.y + '|' + Object.keys(s.cells).filter(k => s.cells[k] === 'wall').join(';');
  s.cache ??= {};
  if (s.cache[sig]) return s.cache[sig];
  const back = {};
  for (let x = 0; x < s.w; x++) for (let y = 0; y < s.h; y++) for (const [id, flip] of STEPS) {
    let cx = x, cy = y, hit = false;
    const ok = CARDS[id].path.every(([dx, dy]) => {
      cx += dx; cy += dy * flip; if (cx === port.x && cy === port.y) hit = true;
      return cx < s.w && cy >= 0 && cy < s.h && (id === 'spike' || s.cells[cx + ',' + cy] !== 'wall');
    });
    if (ok) (back[hit ? port.x + ',' + port.y : cx + ',' + cy] ??= []).push(x + ',' + y);
  }
  const d = { [port.x + ',' + port.y]: 0 }, q = [port.x + ',' + port.y];
  for (const k of q) for (const from of back[k] || []) if (!(from in d)) { d[from] = d[k] + 1; q.push(from); }
  return (s.cache[sig] = d);
}
function choose(s, careless) {
  const ms = moves(s);
  if (!ms.length) return null;
  if (careless) return ms[Math.floor(s.rand() * ms.length)];
  const goals = s.ports.filter(p => !p.got).map(p => cardsTo(s, p));
  const far = ([x, y]) => Math.min(...goals.map(g => g[x + ',' + y] ?? 12)) * 3;
  const score = m => {
    if (m.program) return m.id === 'overload' && s.hand.length ? (s.ice.some(i => Math.abs(i[0] - s.tip[0]) < 2 && Math.abs(i[1] - s.tip[1]) < 2) ? 50 : -5) : -5;
    const end = m.path[m.path.length - 1];
    const danger = s.ice.some(i => Math.abs(i[0] - end[0]) + Math.abs(i[1] - end[1]) <= 1) ? 20 : 0;
    return far(s.tip) - far(end) + m.ports * 12 + m.data * 1.2 - m.trips * 1.5 - danger;
  };
  const best = ms.reduce((a, b) => (score(b) > score(a) ? b : a));
  return score(best) < -2.5 ? null : best;
}

function run(level, deck, secs, seed, { greedy, careless } = {}) {
  const s = create(level, deck, seed);
  while (!s.over && s.time < 40) {
    if (s.got.length && !greedy) { leave(s); break; }
    tick(s, secs * (0.7 + 0.6 * s.rand()));
    if (s.over) break;
    const m = choose(s, careless);
    if (m) play(s, m); else redraw(s);
  }
  return s;
}
function row(label, level, deck, secs, opt) {
  let win = 0, time = 0, plays = 0, trace = 0, ports = 0, ice = 0, purge = 0;
  for (let i = 0; i < N; i++) {
    const s = run(level, deck, secs, 1000 * level + i * 7919 + 1, opt);
    if (s.got.length) { win++; time += s.time; plays += s.plays; }
    trace += s.trace; ports += s.got.length; if (s.over === 'ice') ice++; if (s.over === 'purge') purge++;
  }
  console.log(label.padEnd(34), `any port ${(100 * win / N).toFixed(0).padStart(3)}%`, `time ${(time / win).toFixed(1).padStart(4)}s`,
    `cards ${(plays / win).toFixed(1)}`, `trace ${(trace / N).toFixed(1).padStart(4)}`, `ports ${(ports / N).toFixed(2)}`,
    `ICE ${(100 * ice / N).toFixed(0)}% purge ${(100 * purge / N).toFixed(0)}%`);
}
LEVELS.forEach((lv, i) => {
  if (ONLY && ONLY !== i + 1) return;
  console.log(`\n${i + 1}. ${lv.name}`);
  for (const [p, secs] of Object.entries(PLAYERS)) row(`  ${p}, starter deck, leaves early`, i, STARTER, secs);
  row('  average, starter deck, greedy', i, STARTER, PLAYERS.average, { greedy: true });
  row('  average, 4 found cards', i, [...STARTER, ...FOUND], PLAYERS.average);
  row('  random cards', i, STARTER, PLAYERS.average, { careless: true });
});
