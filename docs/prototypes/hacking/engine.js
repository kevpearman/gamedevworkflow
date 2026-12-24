// Rules of the hacking minigame, with no drawing in them, so the page and
// sim.mjs (automatic players) run exactly the same game.
(function (root) {
  const R = [1, 0], L = [-1, 0], D = [0, 1];

  // path: the cells a card draws through. Cards with a sideways step can be flipped.
  const CARDS = {
    push:     { name: 'Push', text: 'Two ahead', path: [R, R] },
    slip:     { name: 'Slip', text: 'One ahead, one across', path: [R, D] },
    climb:    { name: 'Climb', text: 'Two across', path: [D, D] },
    spike:    { name: 'Spike', text: 'One ahead, breaks a wall or ICE', path: [R], smash: true },
    longhaul: { name: 'Long haul', text: 'Three ahead', path: [R, R, R], found: true },
    zigzag:   { name: 'Zigzag', text: 'Ahead, across, ahead', path: [R, D, R], found: true },
    crawl:    { name: 'Crawlspace', text: 'Jump two ahead, over anything', path: [[2, 0]], found: true },
    sidestep: { name: 'Sidestep', text: 'One across, then draw an extra card', path: [D], extra: 1, found: true },
    doubleback: { name: 'Double back', text: 'One back, two across', path: [L, D, D], found: true },
    // One card for each program in RUN-GAMEPLAY.md. Playing one takes no turn.
    overload: { name: 'Overload', text: 'Clears everything next to you', program: true },
    blackout: { name: 'Blackout', text: 'ICE stands still for 4 cards', program: true },
    decoy:    { name: 'Decoy', text: 'ICE hunts this spot for 3 cards', program: true },
    breaker:  { name: 'Breaker', text: 'Three ahead, smashing everything', path: [R, R, R], smash: true, program: true },
    slowlane: { name: 'Slow Lane', text: 'The purge stops for 3 seconds', program: true },
    spoof:    { name: 'Spoof', text: 'Sensors ignore you for 3 cards', program: true },
    sweep:    { name: 'Sweep', text: 'Draw 2 extra cards', program: true },
    daisy:    { name: 'Daisy Chain', text: 'The next card stays in your hand', program: true },
  };
  const STARTER = ['push', 'push', 'push', 'slip', 'slip', 'slip', 'climb', 'spike'];

  // purge: seconds before it starts, then seconds per column.
  const LEVELS = [
    { name: 'Dock office terminal', place: 'Freight', w: 8, h: 5, walls: 5, trips: 2, data: 2, ice: 0, grace: 5, step: 1.6, ports: ['Bay doors', 'Paydata'] },
    { name: 'Scanning booth', place: 'Freight, security hub', w: 8, h: 5, walls: 6, trips: 4, data: 2, ice: 0, grace: 5, step: 1.5, ports: ['Cameras off', 'Floor map', 'Paydata'] },
    { name: 'Server closet', place: 'Offices', w: 8, h: 5, walls: 6, trips: 4, data: 3, ice: 1, grace: 4.5, step: 1.5, ports: ['New card', 'Paydata', 'Lift code'] },
    { name: 'Specimen vault', place: 'Labs', w: 9, h: 5, walls: 8, trips: 5, data: 3, ice: 1, grace: 4.5, step: 1.4, ports: ['Vault door', 'Gas off', 'Paydata'] },
    { name: 'Guard mess', place: 'Executive', w: 9, h: 5, walls: 8, trips: 6, data: 4, ice: 2, grace: 4.5, step: 1.3, ports: ['Armoury', 'Cameras off', 'Paydata'] },
  ];
  const COST = { start: 4, trip: 2, redraw: 1, thrown: 4 };

  function rng(seed) {
    let a = seed >>> 0;
    return () => {
      a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  function shuffle(a, rand) {
    for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rand() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
    return a;
  }
  const key = (x, y) => x + ',' + y;

  function flood(s, x, y) {            // steps from (x,y) to every cell, walls block
    const dist = { [key(x, y)]: 0 }, q = [[x, y]];
    for (const [cx, cy] of q) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = cx + dx, ny = cy + dy, k = key(nx, ny);
      if (nx < 0 || ny < 0 || nx >= s.w || ny >= s.h || s.cells[k] === 'wall' || k in dist) continue;
      dist[k] = dist[key(cx, cy)] + 1; q.push([nx, ny]);
    }
    return dist;
  }

  function create(levelIndex, deck, seed) {
    const lv = LEVELS[levelIndex], rand = rng(seed);
    for (;;) {
      const s = { level: lv, w: lv.w, h: lv.h, rand, cells: {}, ports: [], ice: [], tip: [0, 2], trail: [[0, 2]],
        draw: shuffle(deck.slice(), rand), discard: [], hand: [], got: [], data: 0, trace: COST.start,
        plays: 0, time: 0, purge: -1, purgeHold: 0, freeze: 0, spoof: 0, decoy: null, daisy: false, iceReady: false, clock: 0, over: null };
      shuffle([...Array(lv.h).keys()], rand).slice(0, lv.ports.length)
        .forEach((y, i) => s.ports.push({ x: lv.w - 1 - (i === 0 ? 0 : Math.floor(rand() * 2)), y, name: lv.ports[i], got: false }));
      const free = [];
      for (let x = 1; x < lv.w; x++) for (let y = 0; y < lv.h; y++)
        if (!s.ports.some(p => p.x === x && p.y === y) && !(x === 1 && y === 2)) free.push([x, y]);
      shuffle(free, rand);
      const put = (n, what) => { while (n-- > 0) s.cells[key(...free.pop())] = what; };
      put(lv.walls, 'wall'); put(lv.trips, 'trip'); put(lv.data, 'data');
      for (let i = 0; i < lv.ice; i++) { const at = free.findIndex(c => c[0] >= 4); s.ice.push(free.splice(at, 1)[0]); }
      const reach = flood(s, 0, 2);
      if (!s.ports.every(p => key(p.x, p.y) in reach)) continue;      // every port has an open road
      if (s.ice.some(c => !(key(...c) in reach))) continue;
      for (let i = 0; i < 3; i++) drawCard(s);
      return s;
    }
  }
  function drawCard(s) {
    if (!s.draw.length) { s.draw = shuffle(s.discard, s.rand); s.discard = []; }
    if (s.draw.length) s.hand.push(s.draw.pop());
  }

  // Every move the current hand allows: one per card and flip.
  function moves(s) {
    const out = [];
    s.hand.forEach((id, slot) => {
      const c = CARDS[id];
      if (!c.path) { out.push({ slot, id, flip: 1, path: [], program: true }); return; }
      for (const flip of c.path.some(p => p[1]) ? [1, -1] : [1]) {
        let [x, y] = s.tip, ok = true, trips = 0, data = 0, ports = 0;
        const path = [];
        for (const [dx, dy] of c.path) {
          x += dx; y += dy * flip;
          const cell = s.cells[key(x, y)];
          if (x < 0 || y < 0 || x >= s.w || y >= s.h || x <= s.purge) { ok = false; break; }
          if (!c.smash && (cell === 'wall' || s.ice.some(i => i[0] === x && i[1] === y))) { ok = false; break; }
          if (cell === 'trip' && !c.smash && s.spoof <= 0) trips++;
          if (cell === 'data') data++;
          if (s.ports.some(p => !p.got && p.x === x && p.y === y)) ports++;
          path.push([x, y]);
        }
        if (ok) out.push({ slot, id, flip, path, trips, data, ports });
      }
    });
    return out;
  }

  function stepIce(s) {
    if (s.freeze > 0) { s.freeze--; return; }
    s.iceReady = !s.iceReady;            // it moves on every second card, so you can see it coming
    if (s.iceReady) return;
    const goal = s.decoy ? s.decoy.at : s.tip, dist = flood(s, ...goal);
    s.ice = s.ice.map(([x, y], n) => {
      let best = [x, y], d = dist[key(x, y)] ?? 99;
      for (const [dx, dy] of [[-1, 0], [0, 1], [0, -1], [1, 0]]) {
        const k = key(x + dx, y + dy);
        if ((dist[k] ?? 99) < d && !s.ice.some((o, m) => m !== n && o[0] === x + dx && o[1] === y + dy)) { d = dist[k]; best = [x + dx, y + dy]; }
      }
      return best;
    });
    if (s.decoy && --s.decoy.left <= 0) s.decoy = null;
    if (s.ice.some(i => i[0] === s.tip[0] && i[1] === s.tip[1])) finish(s, 'ice');
  }
  function finish(s, why) {
    if (s.over) return;
    s.over = why;
    if (why === 'ice' || why === 'purge') s.trace += COST.thrown;
  }

  function play(s, m) {
    if (s.over) return;
    const id = s.hand[m.slot], c = CARDS[id];
    s.hand.splice(m.slot, 1);
    const kept = s.daisy && id !== 'daisy';
    if (kept) { s.daisy = false; s.hand.splice(m.slot, 0, id); } else s.discard.push(id);
    if (c.path) {
      const [ox, oy] = s.tip;
      for (const [x, y] of m.path) {
        const k = key(x, y), cell = s.cells[k];
        if (c.smash) { if (cell === 'wall' || cell === 'trip') delete s.cells[k]; s.ice = s.ice.filter(i => i[0] !== x || i[1] !== y); }
        if (s.cells[k] === 'trip' && s.spoof <= 0) { s.trace += COST.trip; delete s.cells[k]; }
        if (cell === 'data') { s.data += 10; delete s.cells[k]; }
        const port = s.ports.find(p => !p.got && p.x === x && p.y === y);
        if (port) { port.got = true; s.got.push(port.name); if (port.name === 'Paydata') s.data += 30; }
        s.trail.push([x, y]);
      }
      s.tip = m.path[m.path.length - 1].slice();
      if (s.spoof > 0) s.spoof--;
      s.plays++;
      if (s.ports.every(p => p.got)) finish(s, 'all'); else stepIce(s);
    } else {
      const [tx, ty] = s.tip;
      if (id === 'overload') {
        for (let x = tx - 1; x <= tx + 1; x++) for (let y = ty - 1; y <= ty + 1; y++)
          if (s.cells[key(x, y)] === 'wall' || s.cells[key(x, y)] === 'trip') delete s.cells[key(x, y)];
        s.ice = s.ice.filter(i => Math.abs(i[0] - tx) > 1 || Math.abs(i[1] - ty) > 1);
      }
      if (id === 'blackout') s.freeze = 4;
      if (id === 'decoy') s.decoy = { at: s.tip.slice(), left: 3 };
      if (id === 'slowlane') s.purgeHold = 3;
      if (id === 'spoof') s.spoof = 3;
      if (id === 'sweep') { drawCard(s); drawCard(s); }
      if (id === 'daisy') s.daisy = true;
    }
    for (let i = 0; i < (c.extra || 0); i++) drawCard(s);
    while (s.hand.length < 3 && s.draw.length + s.discard.length) drawCard(s);
  }
  function redraw(s) {
    if (s.over) return;
    s.trace += COST.redraw;
    const old = s.hand; s.hand = [];
    for (let i = 0; i < 3; i++) drawCard(s);
    s.discard.push(...old);
    while (s.hand.length < 3) drawCard(s);
    stepIce(s);
  }
  function tick(s, dt, purgeOn = true) {
    if (s.over) return;
    s.time += dt;
    if (!purgeOn) return;
    if (s.purgeHold > 0) { s.purgeHold -= dt; return; }
    s.clock += dt;
    s.purge = s.clock < s.level.grace ? -1 : Math.floor((s.clock - s.level.grace) / s.level.step);
    if (s.tip[0] <= s.purge) finish(s, 'purge');
  }
  const leave = s => finish(s, 'left');

  root.Hack = { CARDS, STARTER, LEVELS, COST, create, moves, play, redraw, tick, leave, flood, rng, shuffle };
})(globalThis);
