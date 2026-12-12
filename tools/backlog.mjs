// Keeps the GitHub project board in step with docs/18-backlog.md.
//   node tools/backlog.mjs                   preview, changes nothing
//   node tools/backlog.mjs --apply           create the missing cards and links (safe to run again, keeps existing texts)
//   node tools/backlog.mjs --update M1-01 …  copy the text, priority and size of these sections to their cards
//   node tools/backlog.mjs --next [M1-01]    the Ready card to build now (or the one given), with its text
// Needs the GitHub CLI, signed in with: gh auth login -s project
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { homedir } from 'node:os';

const OWNER = process.env.OWNER ?? 'sedoussiagh', REPO = process.env.REPO ?? `${OWNER}/Sigilfall`, PROJECT = process.env.PROJECT ?? '5';
const DOC = new URL('../docs/18-backlog.md', import.meta.url);
const WINDOWS_GH = 'C:/Program Files/GitHub CLI/gh.exe';
// The Claude app hides AppData, where gh keeps its settings: use a visible copy if there is one.
const config = `${homedir()}/.config/gh`;
if (!process.env.GH_CONFIG_DIR && existsSync(config)) process.env.GH_CONFIG_DIR = config;

const gh = (args, input) => execFileSync(existsSync(WINDOWS_GH) ? WINDOWS_GH : 'gh', args, { input, encoding: 'utf8', maxBuffer: 1 << 26 });
const json = (args) => JSON.parse(gh([...args, '--format', 'json']));

/** Milestones (`## M1 — Title`) and tasks (`### M1-01 Title`, then `P0 · M · After: M1-02 · human`). */
function parse() {
  const entries = [];
  for (const part of readFileSync(DOC, 'utf8').replace(/\r/g, '').split(/^(?=###? )/m)) {
    const body = part.slice(part.indexOf('\n') + 1).replace(/\n---\s*$/, '').trim();
    let m = part.match(/^## (M\d) — (.+)/);
    if (m) { entries.push({ id: m[1], title: `${m[1]} ${m[2]}`, epic: true, body, after: [] }); continue; }
    m = part.match(/^### (M\d-\d+) (.+)/);
    if (!m) continue;
    const meta = body.match(/^(P[0-2]) · (XS|S|M|L|XL) · After: (.+?)( · human)?\n/);
    if (!meta) throw new Error(`${m[1]}: bad line under the title`);
    entries.push({ id: m[1], title: `${m[1]} ${m[2]}`, priority: meta[1], size: meta[2], human: !!meta[4],
      after: meta[3].match(/M\d-\d+/g) ?? [], body: body.slice(meta[0].length).trim() });
  }
  const ids = entries.map((e) => e.id);
  for (const e of entries) for (const id of e.after)
    if (!ids.includes(id)) throw new Error(`${e.id}: unknown task ${id}`);
  return entries;
}

const idOf = (title) => title.match(/^M\d(-\d+)?(?= )/)?.[0];
const issues = () => {
  const found = {};
  for (const i of JSON.parse(gh(['issue', 'list', '-R', REPO, '--state', 'all', '--limit', '500', '--json', 'number,title,url,state,parent'])))
    if (idOf(i.title)) found[idOf(i.title)] = i;
  return found;
};
const cards = () => json(['project', 'item-list', PROJECT, '--owner', OWNER, '--limit', '500']).items;

function bodyOf(e, known) {
  const after = e.after.map((id) => known[id] ? `${id} (#${known[id].number})` : id).join(', ');
  const how = e.epic ? 'Milestone card: its tasks are the sub-issues below. Move those to **Ready**, not this one.'
    : e.human ? 'For people, not for `/next-task`.' : `Move to **Ready**, then run \`/next-task\` (or \`/next-task ${e.id}\`).`;
  return `${after ? `**After:** ${after}\n\n` : ''}${e.body}\n\n---\n${how}\nText: [docs/18](https://github.com/${REPO}/blob/main/docs/18-backlog.md).\n`;
}

function setFields(entries, known) {
  const project = json(['project', 'view', PROJECT, '--owner', OWNER]).id;
  const fields = json(['project', 'field-list', PROJECT, '--owner', OWNER]).fields;
  const items = cards();
  for (const e of entries) {
    const item = items.find((i) => i.content.number === known[e.id].number);
    const values = { Priority: e.priority, Size: e.size, ...(item.status ? {} : { Status: 'Backlog' }) };
    for (const [name, value] of Object.entries(values)) {
      if (!value || item[name.toLowerCase()] === value) continue;
      const field = fields.find((f) => f.name === name);
      gh(['project', 'item-edit', '--project-id', project, '--id', item.id, '--field-id', field.id,
        '--single-select-option-id', field.options.find((o) => o.name === value).id]);
    }
  }
}

function update(entries, known) {
  for (const e of entries) {
    if (!known[e.id]) throw new Error(`${e.id} has no card: run --apply first`);
    gh(['issue', 'edit', String(known[e.id].number), '-R', REPO, '--title', e.title, '--body-file', '-'], bodyOf(e, known));
    console.log(`updated  #${known[e.id].number}  ${e.title}`);
  }
  setFields(entries, known);
}

function apply(entries) {
  const known = issues();
  const labels = new Set([...entries.map((e) => e.id.slice(0, 2)), 'epic', 'human']);
  for (const name of labels) gh(['label', 'create', name, '-R', REPO, '--force', '--color', { epic: '8A63D2', human: 'F2A541' }[name] ?? '4FB3E8']);
  const created = [];
  for (const e of entries) {
    const label = [e.id.slice(0, 2), ...(e.epic ? ['epic'] : []), ...(e.human ? ['human'] : [])].join(',');
    if (!known[e.id]) {
      const url = gh(['issue', 'create', '-R', REPO, '--title', e.title, '--label', label, '--body-file', '-'], bodyOf(e, known)).trim();
      known[e.id] = { number: Number(url.split('/').pop()), url };
      created.push(e);
      console.log(`created  #${known[e.id].number}  ${e.title}`);
    } else if (e.epic || e.human) gh(['issue', 'edit', String(known[e.id].number), '-R', REPO, '--add-label', label]);
  }
  const onBoard = new Set(cards().map((c) => c.content.number));
  for (const [id, issue] of Object.entries(known)) {
    if (!onBoard.has(issue.number)) gh(['project', 'item-add', PROJECT, '--owner', OWNER, '--url', issue.url]);
    const epic = known[id.slice(0, 2)];
    if (id.includes('-') && epic && !issue.parent) gh(['issue', 'edit', String(issue.number), '-R', REPO, '--parent', String(epic.number)]);
  }
  update(created.filter((e) => e.after.length), known); // now that every number exists
  setFields(entries, known);
  console.log(`${created.length} cards created.`);
}

/** Built = closed, or committed and waiting for a push. */
function next(entries, wanted) {
  const status = {};
  for (const c of cards()) status[c.content.number] = c;
  const known = issues();
  const cardOf = (e) => status[known[e.id]?.number] ?? {};
  const built = (id) => known[id]?.state === 'CLOSED' || status[known[id]?.number]?.status === 'In review';
  const rank = (e) => cardOf(e).priority ?? e.priority;
  if (wanted && !entries.some((e) => e.id === wanted)) throw new Error(`${wanted} isn't in docs/18-backlog.md`);
  const asked = entries.filter((e) => wanted ? e.id === wanted : cardOf(e).status === 'Ready').sort((a, b) => rank(a) < rank(b) ? -1 : rank(a) > rank(b) ? 1 : 0);
  let chosen;
  for (const e of asked) {
    const missing = e.after.filter((id) => !built(id));
    const why = e.epic ? 'milestone card, move its tasks instead' : e.human ? 'needs people' : built(e.id) ? 'already built'
      : missing.length ? `waits for ${missing.join(', ')}` : '';
    if (why) console.log(`SKIPPED  ${e.title}: ${why}`);
    else if (chosen) console.log(`LATER    ${rank(e)} ${e.title}`);
    else chosen = e;
  }
  if (!chosen) { console.log('NOTHING TO BUILD'); return; }
  // Only the owner can edit a card; anyone can comment on it, so comments are left out.
  const { number } = known[chosen.id];
  console.log(`NEXT     #${number} ${rank(chosen)} ${chosen.title}\n`);
  console.log(JSON.parse(gh(['issue', 'view', String(number), '-R', REPO, '--json', 'body'])).body);
}

const [mode, ...ids] = process.argv.slice(2);
const entries = parse();
if (mode === '--apply') apply(entries);
else if (mode === '--update') update(entries.filter((e) => ids.includes(e.id)), issues());
else if (mode === '--next') next(entries, ids[0]);
else {
  for (const e of entries) console.log(`${e.epic ? '' : `  ${e.priority} ${e.size.padEnd(2)} `}${e.title}${e.human ? ' (human)' : ''}${e.after.length ? `  <- ${e.after.join(', ')}` : ''}`);
  console.log(`\n${entries.length} cards. Nothing was changed.`);
}
