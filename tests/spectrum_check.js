// Checks shell/island/spectrum.js. Run by tests/test_spectrum.py (needs node).
const fs = require('fs');
const src = fs.readFileSync(require('path').join(__dirname, '..', 'shell', 'island', 'spectrum.js'), 'utf8').replace('.pragma library', '');
const m = {}; new Function('module', src + '; module.exports = {step, stepAll, bandAt, inside, resample};')(m);
const S = m.exports; let ok = 0;
function eq(a, b, msg) { if (Math.abs(a - b) > 1e-9) { console.log('FAIL', msg, a, b); process.exitCode = 1 } else ok++ }
eq(S.step(0, 1, 0.85, 0.16), 0.85, 'attack');
eq(S.step(1, 0, 0.85, 0.16), 0.84, 'release');
eq(S.bandAt([0, 1], 0.5), 0.5, 'interp');
eq(S.bandAt([0, 1], 1), 1, 'interp end');
const sq = [{x:0,y:0},{x:10,y:0},{x:10,y:10},{x:0,y:10}];
if (!S.inside(sq, 5, 5) || S.inside(sq, 15, 5)) { console.log('FAIL inside'); process.exitCode = 1 } else ok++;
const r = S.resample(sq, 2, true);
if (r.length !== 20) { console.log('FAIL resample count', r.length); process.exitCode = 1 } else ok++;
const o = S.resample([{x:0,y:0},{x:10,y:0}], 5, false);
if (o.length !== 3) { console.log('FAIL open resample', o.length); process.exitCode = 1 } else ok++;
console.log('spectrum.js checks passed:', ok);
