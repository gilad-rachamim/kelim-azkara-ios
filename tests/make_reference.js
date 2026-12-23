// יוצר reference.json מהכלי שבאתר (hebcal + הכללים של kodesh-yahrzeit.js). הרצה: node tests/make_reference.js <hebcal.min.js>
const vm = require('vm'), fs = require('fs'), path = require('path');
const ctx = { window: {}, console, Intl }; ctx.globalThis = ctx; ctx.self = ctx.window;
vm.createContext(ctx); vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), ctx);
const H = ctx.hebcal || ctx.window.hebcal, HD = H.HDate;
const D = vm.runInContext('Date', ctx);
const iso = d => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
function occ(r, hy) {
  let hd = null;
  if (r.y) {
    if (hy <= r.y) return null;
    const g0 = H.HebrewCalendar.getYahrzeit(hy, new HD(r.d, r.m, r.y)); if (g0) hd = new HD(g0);
    if (!hd) return null;
  } else {
    let m = r.m; const leap = HD.isLeapYear(hy);
    if (m === 12 || m === 13) m = leap ? (r.ap ? (r.mh === 'ash' ? 12 : 13) : r.m) : 12;
    const d = Math.min(r.d, HD.daysInMonth(m, hy)); hd = new HD(d, m, hy);
  }
  if (r.ap && r.mh && HD.isLeapYear(hy)) hd = new HD(r.d, r.mh === 'ash' ? 12 : 13, hy);
  return iso(hd.greg());
}
let seed = 7; const rnd = n => (seed = (seed * 48271) % 2147483647) % n;
const convert = [], yahrzeit = [];
for (let i = 0; i < 600; i++) {
  const g = new D(1950, 0, 1 + rnd(36500)), h = new HD(g);
  convert.push([iso(g), h.getDate(), h.getMonth(), h.getFullYear()]);
}
function add(d, m, y, ap, mh, hy) {
  const r = { d, m, y, ap, mh };
  const eleven = y && mh === 'ma' ? iso(new HD(d, m, y).add(11, 'month').greg()) : '';
  yahrzeit.push({ d, m, y, ap, mh, hy, date: occ(r, hy) || '', eleven });
}
for (let i = 0; i < 2500; i++) {
  const y = rnd(3) ? 5700 + rnd(90) : 0;
  let m = 1 + rnd(13); const leapRef = y ? HD.isLeapYear(y) : true;
  if (m === 13 && !leapRef) m = 12;
  const d = 1 + rnd(y ? HD.daysInMonth(m, y) : 30);
  const ap = m === 12 && (y ? !HD.isLeapYear(y) : rnd(2) === 0);
  add(d, m, y, ap, ['', 'ma', 'ash'][rnd(3)], 5787 + rnd(12));
}
// מקרי קצה: ל׳ בחשוון, בכסלו ובאדר א׳
for (let y = 5740; y < 5790; y++) for (const m of [8, 9, 12]) if (HD.daysInMonth(m, y) === 30) for (let hy = 5787; hy < 5793; hy++) add(30, m, y, false, '', hy);
fs.writeFileSync(path.join(__dirname, 'reference.json'), JSON.stringify({ convert, yahrzeit }));
console.log(convert.length, yahrzeit.length);
