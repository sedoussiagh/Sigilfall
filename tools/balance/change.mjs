// Applies the changes of try.sh to the class files of a folder. Usage: node tools/balance/change.mjs <changes.json> <folder>
import fs from 'node:fs';

const [file, folder] = process.argv.slice(2);
for (const [path, value] of Object.entries(JSON.parse(fs.readFileSync(file, 'utf8')))) {
  const [hero, ...keys] = path.split('.');
  const name = `${folder}/${hero}.json`;
  const data = JSON.parse(fs.readFileSync(name, 'utf8'));
  let at = data;
  if (keys.length > 1) {
    at = [...data.abilities, ...(data.second_style ?? [])].find((a) => a.id === keys[0]);
    // hero.spell.targeting.range, or hero.spell.<number of the effect>.key
    if (keys.length > 2) at = /^\d+$/.test(keys[1]) ? at?.effects[keys[1]] : at?.[keys[1]];
  }
  const key = keys.at(-1);
  if (!at || !(key in at)) throw new Error(`no ${path}`);
  console.log(`${path}: ${JSON.stringify(at[key])} -> ${JSON.stringify(value)}`);
  if (value === null) delete at[key]; else at[key] = value;
  fs.writeFileSync(name, JSON.stringify(data));
}
