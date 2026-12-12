// Several exact replacements in one call, for scripted edits: the old text must be there exactly once, or nothing changes in that file.
// import { ed } from '<repo>/tools/edit.mjs'; ed('path', [['old', 'new'], …]);
import fs from 'node:fs';

export function ed(path, pairs) {
  const raw = fs.readFileSync(path, 'utf8');
  let text = raw.replace(/\r\n/g, '\n');
  const bad = [];
  for (const [before, after] of pairs) {
    const found = text.split(before).length - 1;
    if (found === 1) text = text.replace(before, () => after);
    else bad.push(`${found}x: ${before.slice(0, 80)}`);
  }
  if (bad.length) return console.log(`UNCHANGED ${path}\n  ${bad.join('\n  ')}`);
  fs.writeFileSync(path, raw.includes('\r\n') ? text.replace(/\n/g, '\r\n') : text);
  console.log(`${path} ok`);
}
