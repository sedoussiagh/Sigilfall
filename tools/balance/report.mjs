// Reads the matches written by styles.sh. Usage: node tools/balance/report.mjs [--html page.html] <file.jsonl> [more files]
// The console shows the matches where both bots have the same level; the page shows everything (page.mjs).
import fs from 'node:fs';
import { duels, offDuels, writePage } from './page.mjs';

const args = process.argv.slice(2);
const at = args.indexOf('--html');
const html = at >= 0 ? args.splice(at, 2)[1] : null;
const read = args.flatMap((f) => fs.readFileSync(f, 'utf8').trim().split('\n').filter(Boolean).map(JSON.parse)).filter((g) => g.winner >= 0);
if (html) {
  writePage(read, args, html);
  const pairs = duels(read), off = offDuels(pairs);
  console.log(!pairs.length ? 'No duel at the same level.' : off.length ? `${off.length} duels of ${pairs.length} out of 40-60%:` : `All ${pairs.length} duels are between 40 and 60%.`);
  for (const x of off) console.log(`  ${x.a} - ${x.b}: ${x.rate}% for ${x.a} (${x.n} matches; ${x.byLevel.join(', ')})`);
  console.log(`Report: ${html}\n`);
}
const games = read.filter((g) => !g.levels || g.levels[0] === g.levels[1]);
if (games.length < read.length) console.log(`${read.length - games.length} matches between two levels: only in the page.`);
if (!games.length) process.exit(0);
const heroes = [...new Set(games.flatMap((g) => [g.a, g.b]))].sort();
const pct = (w, n) => (n ? Math.round((100 * w) / n) : 0);
const error = (w, n) => (n ? Math.round(100 * Math.sqrt(0.25 / n)) : 0);
const pad = (x, n) => String(x).padStart(n);
const add = (t, k, v) => (t[k] = (t[k] ?? 0) + v);

/** The match seen from `hero`: won, its rounds, its numbers. */
function sides(g) {
  return [0, 1].map((s) => ({ hero: s ? g.b : g.a, foe: s ? g.a : g.b, won: g.winner === s, ban: s ? '' : g.ban,
    rounds: g.rounds.length, roundsWon: g.rounds.filter((r) => r === s).length, turns: g.turns_of[s], casts: g.casts[s], dealt: g.dealt[s], map: g.map }));
}
const all = games.flatMap(sides);

if (games.some((g) => g.ban)) {
  console.log('Wins without a spell: the lower, the more the hero needs it');
  for (const hero of heroes) {
    const mine = all.filter((x) => x.hero === hero && x.ban);
    for (const ban of [...new Set(mine.map((x) => x.ban))]) {
      const l = mine.filter((x) => x.ban === ban);
      const won = l.filter((x) => x.won).length;
      const r = l.reduce((t, x) => t + x.roundsWon, 0), n = l.reduce((t, x) => t + x.rounds, 0);
      console.log(`${hero.padEnd(18)} ${ban.padEnd(14)} matches ${pad(pct(won, l.length), 3)}%  rounds ${pad(pct(r, n), 3)}% ±${error(r, n)}`);
    }
  }
} else {
  console.log(`${games.length} matches. Wins of the hero of the line, in % of matches (then of rounds)\n`);
  console.log(''.padEnd(18) + heroes.map((h) => pad(h.replace(/^(.).*?(:(.{4}).*)?$/, (m, a, b, c) => a.toUpperCase() + (c ? '.' + c : '')), 9)).join('') + '      all');
  for (const hero of heroes) {
    const cells = heroes.map((foe) => {
      const l = all.filter((x) => x.hero === hero && x.foe === foe && hero !== foe);
      return l.length ? `${pct(l.filter((x) => x.won).length, l.length)}(${pct(l.reduce((t, x) => t + x.roundsWon, 0), l.reduce((t, x) => t + x.rounds, 0))})` : '-';
    });
    const l = all.filter((x) => x.hero === hero && x.foe !== hero);
    const r = l.reduce((t, x) => t + x.roundsWon, 0), n = l.reduce((t, x) => t + x.rounds, 0);
    console.log(hero.padEnd(18) + cells.map((c) => pad(c, 9)).join('') + `   ${pct(l.filter((x) => x.won).length, l.length)}(${pct(r, n)}) ±${error(1, l.length)}`);
  }
  const rounds = games.reduce((t, g) => t + g.rounds.length, 0);
  const turns = games.flatMap((g) => g.turns).sort((a, b) => a - b);
  console.log(`\nFirst player wins ${pct(games.reduce((t, g) => t + g.first, 0), rounds)}% of rounds. Turns per round: median ${turns[turns.length >> 1]}, 10% under ${turns[Math.floor(turns.length * 0.1)]}, 10% over ${turns[Math.floor(turns.length * 0.9)]}.`);
  console.log('\nBy map, matches won in %:');
  for (const map of [...new Set(games.map((g) => g.map))]) console.log('  ' + map.padEnd(14) + heroes.map((h) => { const l = all.filter((x) => x.hero === h && x.foe !== h && x.map === map); return `${h} ${pct(l.filter((x) => x.won).length, l.length)}`; }).join(', '));
  console.log('\nPer round: casts, and damage by source');
  for (const hero of heroes) {
    const l = all.filter((x) => x.hero === hero), n = l.reduce((t, x) => t + x.rounds, 0), casts = {}, dealt = {};
    for (const x of l) { for (const k in x.casts) add(casts, k, x.casts[k]); for (const k in x.dealt) add(dealt, k, x.dealt[k]); }
    const show = (t, d) => Object.entries(t).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${(v / n).toFixed(d)}`).join(', ');
    console.log(`${hero} (${(l.reduce((t, x) => t + x.turns, 0) / n).toFixed(1)} turns)\n  casts: ${show(casts, 2)}\n  damage: ${show(dealt, 0)}`);
  }
}
if (games.every((g) => g.a === g.b)) console.log(`\nCarefulBot wins ${pct(games.filter((g) => g.winner === 0).length, games.length)}% against GreedyBot`);
