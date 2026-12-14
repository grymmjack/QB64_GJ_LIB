// node TEST/expr-test.js - the browser kit's expression engine (the language UX translates for RmlUi)
const U = require("../BROWSER-KIT/ux.js");
let pass = 0, fail = 0;
const vars = { SPEED: 40, MODE: "WAVE", WRAP: -1, W: 320, "NAME$": "ab" };
const look = (n) => { if (n in vars) return vars[n]; throw new Error("unknown " + n); };
function T(e, want) {
  let got;
  try { got = U.ev(U.parse(e), look); } catch (x) { got = "ERR:" + x.message; }
  if (JSON.stringify(got) === JSON.stringify(want)) pass++;
  else { fail++; console.log("FAIL", e, "got", got, "want", want); }
}
T("1+2*3", 7); T("(1+2)*3", 9); T("2^3^2", 512); T("-2^2", -4); T("10 MOD 3", 1); T("7 \\ 2", 3); T("10 - 2 - 3", 5);
T('MODE = "WAVE"', -1); T("MODE = 'NOISE'", 0); T('mode <> "x"', -1); T("NOT WRAP", 0); T("NOT 0", -1); T("NOT 1", 0);
T('SPEED > 10 AND MODE = "WAVE"', -1); T("SPEED > 50 OR WRAP", -1); T("1 XOR 1", 0); T("NOT SPEED > 50", -1);
T("W / 2", 160); T("MAX(1, SPEED, 3)", 40); T("CLAMP(500,0,255)", 255); T("UCASE$(name$)", "AB");
T('LEFT$("HELLO",2)', "HE"); T('MID$("HELLO",2,3)', "ELL"); T('RIGHT$("HELLO",3)', "LLO");
T("STR$(3.5)", "3.5"); T('"X" + STR$(SPEED)', "X40"); T('SPEED + " PX"', "40 PX"); T('IIF(WRAP, "ON", "OFF")', "ON");
T("&HFF", 255); T("TRUE", -1); T("HEX$(255)", "FF"); T("FORMAT$(3.14159,2)", "3.14");
T("1 +", "ERR:expression ends too early"); T("FOO", "ERR:unknown FOO"); T("BAR(1)", "ERR:unknown function BAR");
const st = U.parseStatements('SPEED = 40: MODE = "NOISE"');
if (st.length === 2 && st[1].name === "MODE") pass++; else { fail++; console.log("FAIL statements"); }
console.log(pass + " passed, " + fail + " failed");
process.exit(fail ? 1 : 0);
