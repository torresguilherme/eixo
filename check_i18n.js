const fs = require('fs');
const path = require('path');

const root = '/app/app/javascript/dashboard';
function loadLocale(loc) {
  const dir = path.join(root, 'i18n/locale', loc);
  const merged = {};
  for (const f of fs.readdirSync(dir)) {
    if (!f.endsWith('.json')) continue;
    Object.assign(merged, JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')));
  }
  return merged;
}
function get(obj, key) {
  return key.split('.').reduce((o, k) => (o == null ? undefined : o[k]), obj);
}
const en = loadLocale('en');
const pt = loadLocale('pt_BR');

const dirs = [
  path.join(root, 'components-next/copilot'),
  path.join(root, 'components/copilot'),
];
const keys = new Set();
const re = /[$\s(]t\(\s*['"]([A-Za-z0-9_.]+)['"]/g;
function walk(d) {
  for (const f of fs.readdirSync(d)) {
    const p = path.join(d, f);
    const s = fs.statSync(p);
    if (s.isDirectory()) { walk(p); continue; }
    if (!f.endsWith('.vue') || f.includes('.story.')) continue;
    const txt = fs.readFileSync(p, 'utf8');
    let m;
    while ((m = re.exec(txt))) keys.add(m[1]);
  }
}
dirs.forEach(walk);

const missingEn = [];
const missingPt = [];
for (const k of [...keys].sort()) {
  if (get(en, k) === undefined) missingEn.push(k);
  if (get(pt, k) === undefined) missingPt.push(k);
}
console.log('total keys used:', keys.size);
console.log('\nMISSING in en (' + missingEn.length + '):');
missingEn.forEach(k => console.log('  ' + k));
console.log('\nMISSING in pt_BR (' + missingPt.length + '):');
missingPt.forEach(k => console.log('  ' + k));
