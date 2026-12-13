// The balance report as one HTML page, from the matches written by styles.sh. Used by report.mjs --html.
import fs from 'node:fs';

const LEVELS = ['apprentice', 'duelist', 'master'];
const LOW = 40, HIGH = 60;
const pct = (w, n) => (n ? Math.round((100 * w) / n) : null);
const error = (n) => (n ? Math.round(100 * Math.sqrt(0.25 / n)) : 0);
const sum = (l, f) => l.reduce((t, x) => t + f(x), 0);
const add = (t, k, v) => (t[k] = (t[k] ?? 0) + v);
const esc = (s) => String(s).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[c]);
const quantile = (l, q) => (l.length ? [...l].sort((a, b) => a - b)[Math.min(l.length - 1, Math.floor(l.length * q))] : '-');
const name = (h) => esc(h.replace(/^(\w)/, (c) => c.toUpperCase()).replace(':', ' · '));
const levelsOf = (g) => g.levels ?? ['master', 'master'];

/** One side of a match: the hero, its level and its numbers. */
function sides(g) {
  return [0, 1].map((s) => ({ hero: s ? g.b : g.a, foe: s ? g.a : g.b, level: levelsOf(g)[s], foeLevel: levelsOf(g)[1 - s],
    won: g.winner === s, rounds: g.rounds.length, roundsWon: g.rounds.filter((r) => r === s).length, turns: g.turns_of[s],
    casts: g.casts[s], dealt: g.dealt[s], taken: g.dealt[1 - s], absorbed: g.absorbed[s], map: g.map }));
}

/** A cell coloured by how far the win rate is from 50%. */
function cell(w, n, title = '') {
  if (!n) return '<td class="none">-</td>';
  const p = pct(w, n), far = Math.min(1, Math.abs(p - 50) / 30);
  const hue = p >= 50 ? 140 : 0;
  const bg = Math.abs(p - 50) <= 10 ? 'transparent' : `hsla(${hue}, 60%, 45%, ${(0.15 + 0.55 * far).toFixed(2)})`;
  return `<td style="background:${bg}" title="${esc(title || `${w} / ${n}`)}">${p}%<small> ${n}</small></td>`;
}

function table(head, rows) {
  return `<table><tr>${head.map((h) => `<th>${h}</th>`).join('')}</tr>\n${rows.map((r) => `<tr>${r.join('')}</tr>`).join('\n')}</table>`;
}

/** Wins of the hero of the line against the hero of the column. */
function matrix(all, heroes) {
  const rows = heroes.map((hero) => {
    const mine = all.filter((x) => x.hero === hero && x.foe !== hero);
    return [`<th>${name(hero)}</th>`, ...heroes.map((foe) => {
      const l = mine.filter((x) => x.foe === foe);
      return hero === foe ? '<td class="none">·</td>' : cell(l.filter((x) => x.won).length, l.length);
    }), cell(mine.filter((x) => x.won).length, mine.length, `±${error(mine.length)} points`)];
  });
  return table(['', ...heroes.map(name), 'all'], rows);
}

/** Every duel between two heroes at the same level: wins of `a`, matches, and the rate at each level. */
export function duels(games) {
  const heroes = [...new Set(games.flatMap((g) => [g.a, g.b]))].sort();
  const levels = LEVELS.filter((l) => games.some((g) => levelsOf(g).includes(l)));
  const all = games.filter((g) => levelsOf(g)[0] === levelsOf(g)[1]).flatMap(sides);
  const pairs = [];
  for (const [i, a] of heroes.entries()) for (const b of heroes.slice(i + 1)) {
    const l = all.filter((x) => x.hero === a && x.foe === b);
    if (!l.length) continue;
    const w = l.filter((x) => x.won).length, rate = pct(w, l.length);
    const byLevel = levels.map((lv) => { const k = l.filter((x) => x.level === lv); return k.length ? `${lv} ${pct(k.filter((x) => x.won).length, k.length)}%` : ''; }).filter(Boolean);
    pairs.push({ a, b, w, n: l.length, rate, byLevel });
  }
  return pairs;
}

/** The duels out of 40-60%, farthest first. */
export function offDuels(pairs) {
  return pairs.filter((x) => x.rate < LOW || x.rate > HIGH).sort((x, y) => Math.abs(y.rate - 50) - Math.abs(x.rate - 50));
}

export function page(games, files) {
  const heroes = [...new Set(games.flatMap((g) => [g.a, g.b]))].sort();
  const maps = [...new Set(games.map((g) => g.map))].sort();
  const levels = LEVELS.filter((l) => games.some((g) => levelsOf(g).includes(l)));
  const even = games.filter((g) => levelsOf(g)[0] === levelsOf(g)[1]);
  const mixed = games.filter((g) => levelsOf(g)[0] !== levelsOf(g)[1]);
  const all = even.flatMap(sides);
  const out = [];
  const h2 = (id, title) => out.push(`<h2 id="${id}">${title}</h2>`);
  const p = (text) => out.push(`<p>${text}</p>`);

  // Duels out of 40-60%, the main reason to read this page.
  const pairs = duels(games);
  const off = offDuels(pairs).filter((x) => x.rate < LOW || x.rate > HIGH).sort((x, y) => Math.abs(y.rate - 50) - Math.abs(x.rate - 50));
  const heroRates = heroes.map((h) => { const l = all.filter((x) => x.hero === h && x.foe !== h); return { h, rate: pct(l.filter((x) => x.won).length, l.length), n: l.length }; });

  h2('off', `Duels out of ${LOW}–${HIGH}% <small>(${off.length} of ${pairs.length})</small>`);
  p(`Only matches where both bots have the same level. The margin of error is about ±${error(pairs.length ? Math.round(sum(pairs, (x) => x.n) / pairs.length) : 0)} points per duel: trust large gaps.`);
  out.push(off.length ? table(['Duel', 'Winner', 'Wins', 'Matches', 'By level'], off.map((x) => {
    const [win, lose, r] = x.rate >= 50 ? [x.a, x.b, x.rate] : [x.b, x.a, 100 - x.rate];
    return [`<td>${name(x.a)} – ${name(x.b)}</td>`, `<td><b>${name(win)}</b> over ${name(lose)}</td>`, cell(r, 100, `±${error(x.n)}`).replace(/<small>.*<\/small>/, ''), `<td>${x.n}</td>`, `<td>${x.byLevel.join(', ')}</td>`];
  })) : '<p class="good">Every duel is between 40 and 60%.</p>');
  const offHeroes = heroRates.filter((x) => x.rate !== null && (x.rate < 45 || x.rate > 55));
  p(`Heroes out of 45–55% against all the others: ${offHeroes.length ? offHeroes.map((x) => `<b>${name(x.h)}</b> ${x.rate}%`).join(', ') : 'none'}.`);

  h2('duels', 'Wins by duel');
  p('Wins of the hero of the line, in % of matches; the small number is the matches played.');
  out.push('<h3>All levels together</h3>', matrix(all, heroes));
  if (levels.length > 1) for (const lv of levels) out.push(`<h3>${lv}</h3>`, matrix(all.filter((x) => x.level === lv), heroes));

  if (mixed.length) {
    h2('levels', 'Levels against each other');
    const ms = mixed.flatMap(sides);
    p('Wins of the level of the line against the level of the column, all heroes together. The card M1-10 asks Master to beat Apprentice in at least 80%.');
    out.push(table(['', ...levels], levels.map((lv) => [`<th>${lv}</th>`, ...levels.map((foe) => {
      if (lv === foe) return '<td class="none">·</td>';
      const l = ms.filter((x) => x.level === lv && x.foeLevel === foe);
      return cell(l.filter((x) => x.won).length, l.length);
    })])));
    const mirror = ms.filter((x) => x.hero === x.foe);
    if (mirror.length) {
      p('The same, with the same hero on both sides (tournament.sh -m): the levels alone, without the gaps between heroes.');
      out.push(table(['', ...levels], levels.map((lv) => [`<th>${lv}</th>`, ...levels.map((foe) => {
        if (lv === foe) return '<td class="none">·</td>';
        const l = mirror.filter((x) => x.level === lv && x.foeLevel === foe);
        return cell(l.filter((x) => x.won).length, l.length);
      })])));
    }
    p('Each hero played by the higher level against the lower one: the more it gains, the more it needs a good player.');
    out.push(table(['Hero', ...levels.flatMap((a, i) => levels.slice(i + 1).map((b) => `${b} over ${a}`))], heroes.map((h) => [`<th>${name(h)}</th>`,
      ...levels.flatMap((a, i) => levels.slice(i + 1).map((b) => { const l = ms.filter((x) => x.hero === h && x.level === b && x.foeLevel === a); return cell(l.filter((x) => x.won).length, l.length); }))])));
  }

  h2('first', 'First player');
  const firstOf = (l) => [sum(l, (g) => g.first), sum(l, (g) => g.rounds.length)];
  const firstRow = (label, l) => { const [w, n] = firstOf(l); return [`<th>${label}</th>`, cell(w, n), `<td>±${error(n)}</td>`]; };
  p('Rounds won by the player who plays first in the round. Target: 45–55%.');
  out.push(table(['', 'Rounds won', 'Error'], [firstRow('All', games), ...levels.map((lv) => firstRow(`${lv} (same level)`, even.filter((g) => levelsOf(g)[0] === lv))), ...maps.map((m) => firstRow(m, games.filter((g) => g.map === m)))]));

  h2('length', 'Length of the rounds');
  const lengthRow = (label, l) => { const t = l.flatMap((g) => g.turns), r = sum(l, (g) => g.rounds.length);
    return [`<th>${label}</th>`, `<td>${quantile(t, 0.5)}</td>`, `<td>${quantile(t, 0.1)}</td>`, `<td>${quantile(t, 0.9)}</td>`, `<td>${l.length ? (r / l.length).toFixed(2) : '-'}</td>`, `<td>${pct(l.filter((g) => g.rounds.length === 2).length, l.length) ?? '-'}%</td>`]; };
  p('Turns per round (both players together), rounds per match, and matches won 2–0.');
  out.push(table(['', 'Median', '10% under', '10% over', 'Rounds per match', '2–0'], [lengthRow('All', games), ...levels.map((lv) => lengthRow(lv, even.filter((g) => levelsOf(g)[0] === lv))), ...maps.map((m) => lengthRow(m, games.filter((g) => g.map === m)))]));

  h2('heroes', 'Heroes');
  p('Same-level matches. Damage per round: dealt, taken, and absorbed by its shields.');
  out.push(table(['Hero', 'Matches won', 'Rounds won', 'Turns per round', 'Dealt', 'Taken', 'Absorbed', 'Spell used most'], heroes.map((h) => {
    const l = all.filter((x) => x.hero === h), n = sum(l, (x) => x.rounds) || 1, casts = {};
    for (const x of l) for (const k in x.casts) add(casts, k, x.casts[k]);
    const top = Object.entries(casts).filter(([k]) => k !== 'basic').sort((a, b) => b[1] - a[1])[0];
    const others = l.filter((x) => x.foe !== h), orn = sum(others, (x) => x.rounds);
    return [`<th>${name(h)}</th>`, cell(others.filter((x) => x.won).length, others.length), cell(sum(others, (x) => x.roundsWon), orn),
      `<td>${(sum(l, (x) => x.turns) / n).toFixed(1)}</td>`, `<td>${Math.round(sum(l, (x) => sum(Object.values(x.dealt), (v) => v)) / n)}</td>`,
      `<td>${Math.round(sum(l, (x) => sum(Object.values(x.taken), (v) => v)) / n)}</td>`, `<td>${Math.round(sum(l, (x) => x.absorbed) / n)}</td>`,
      `<td>${top ? `${esc(top[0])} ${(top[1] / n).toFixed(2)}` : '-'}</td>`];
  })));

  h2('spells', 'Spells and damage of each hero');
  p('Per round: casts, damage by source (a spell, or what it leaves: fire, collision, explosion…), and damage per cast.');
  out.push('<div class="grid">');
  for (const h of heroes) {
    const l = all.filter((x) => x.hero === h), n = sum(l, (x) => x.rounds) || 1, casts = {}, dealt = {};
    for (const x of l) { for (const k in x.casts) add(casts, k, x.casts[k]); for (const k in x.dealt) add(dealt, k, x.dealt[k]); }
    const keys = [...new Set([...Object.keys(casts), ...Object.keys(dealt)])].sort((a, b) => (dealt[b] ?? 0) - (dealt[a] ?? 0) || (casts[b] ?? 0) - (casts[a] ?? 0));
    out.push(`<div><h3>${name(h)}</h3>`, table(['', 'Casts', 'Damage', 'Per cast'], keys.map((k) => [`<td>${esc(k)}</td>`,
      `<td>${casts[k] ? (casts[k] / n).toFixed(2) : ''}</td>`, `<td>${dealt[k] ? Math.round(dealt[k] / n) : ''}</td>`,
      `<td>${casts[k] && dealt[k] ? Math.round(dealt[k] / casts[k]) : ''}</td>`])), '</div>');
  }
  out.push('</div>');

  h2('maps', 'Maps');
  p('Matches won by each hero on each map, same level.');
  out.push(table(['Hero', ...maps], heroes.map((h) => [`<th>${name(h)}</th>`, ...maps.map((m) => { const l = all.filter((x) => x.hero === h && x.foe !== h && x.map === m); return cell(l.filter((x) => x.won).length, l.length); })])));

  const summary = `${games.length} matches (${even.length} at the same level, ${mixed.length} between two levels), ${heroes.length} heroes, ${maps.length} maps, levels: ${levels.join(', ')}.`;
  return `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Sigilfall balance report</title>
<style>
body { font: 14px/1.45 system-ui, sans-serif; margin: 24px auto; max-width: 1400px; padding: 0 16px; color: #1d2430; background: #f7f5f0; }
h1 { margin-bottom: 0; } h2 { margin-top: 36px; border-bottom: 2px solid #c9a24a; padding-bottom: 4px; } h3 { margin: 18px 0 6px; }
nav a { margin-right: 14px; } table { border-collapse: collapse; margin: 6px 0 12px; background: #fff; }
th, td { border: 1px solid #ddd8cc; padding: 3px 7px; text-align: center; white-space: nowrap; } th { background: #efeadf; text-align: left; }
td small { color: #777; font-size: 10px; } td.none { color: #bbb; } .good { color: #1b7a3a; font-weight: bold; }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(330px, 1fr)); gap: 0 18px; } .grid td:first-child { text-align: left; }
.meta { color: #666; }
</style></head><body>
<h1>Sigilfall balance report</h1>
<p class="meta">${esc(new Date().toLocaleString('en-GB'))} · ${esc(files.join(', '))}<br>${summary}</p>
<nav><a href="#off">Out of 40–60%</a><a href="#duels">Duels</a>${mixed.length ? '<a href="#levels">Levels</a>' : ''}<a href="#first">First player</a><a href="#length">Rounds</a><a href="#heroes">Heroes</a><a href="#spells">Spells</a><a href="#maps">Maps</a></nav>
${out.join('\n')}
<p class="meta">Bots are crude: human playtests win over simulations. Colours: white within 40–60%, green above, red below.</p>
</body></html>\n`;
}

/** Writes the page to `path`. */
export function writePage(games, files, path) {
  fs.writeFileSync(path, page(games, files));
}
