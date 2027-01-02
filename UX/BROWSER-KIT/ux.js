/* ux.js - the UX behaviour a browser lacks, for designing forms in a browser.
 *
 * <script src="ux.js" defer></script> in a form page (UX itself skips this file).
 * Gives the page: the value store (name=), show-if / enable-if, {expr} in text and
 * attributes, on-click statements, actions (submit / cancel / reset / close / any),
 * <tabs>, segmented buttons, toggle buttons, <input type="key">, and a VALUES panel
 * with what the program would read (UX_values$) and the event log.
 *
 * The expression language is the one UX translates for RmlUi (docs/SUPPORT.md section 6):
 * BASIC-flavoured, case-insensitive names, -1 / 0 truth values.
 * Stand-in host: window.UX_HOST = { vars: { W: 320, H: 200 } } (set before this file to change it).
 */
(function () {
  "use strict";

  // ------------------------------------------------------------------ expressions
  const FUNCS = {
    ABS: (a) => Math.abs(num(a)),
    INT: (a) => Math.floor(num(a)),
    FIX: (a) => Math.trunc(num(a)),
    SGN: (a) => Math.sign(num(a)),
    SQR: (a) => Math.sqrt(num(a)),
    MIN: (...a) => Math.min(...a.map(num)),
    MAX: (...a) => Math.max(...a.map(num)),
    CLAMP: (v, lo, hi) => Math.min(Math.max(num(v), num(lo)), num(hi)),
    LEN: (s) => str(s).length,
    "UCASE$": (s) => str(s).toUpperCase(),
    "LCASE$": (s) => str(s).toLowerCase(),
    "LEFT$": (s, n) => str(s).slice(0, Math.max(0, num(n))),
    "RIGHT$": (s, n) => { s = str(s); n = Math.max(0, num(n)); return n ? s.slice(-n) : ""; },
    "MID$": (s, p, n) => { s = str(s); p = Math.max(1, num(p)) - 1; return n === undefined ? s.slice(p) : s.substr(p, Math.max(0, num(n))); },
    "STR$": (a) => fmt(num(a)),                 // UX's STR$ has no leading space
    VAL: (s) => { const v = parseFloat(str(s)); return isNaN(v) ? 0 : v; },
    "HEX$": (a) => (Math.trunc(num(a)) >>> 0).toString(16).toUpperCase(),
    "FORMAT$": (a, places) => num(a).toFixed(Math.max(0, Math.min(10, num(places)))),
    IIF: (c, a, b) => (truthy(c) ? a : b),
  };

  function num(v) { if (typeof v === "number") return v; const f = parseFloat(v); return isNaN(f) ? 0 : f; }
  function str(v) { return typeof v === "number" ? fmt(v) : String(v); }
  function truthy(v) { return typeof v === "number" ? v !== 0 : v !== "" && v !== "0"; }
  function bool(b) { return b ? -1 : 0; }
  function fmt(v) {
    if (typeof v !== "number") return String(v);
    if (Number.isInteger(v)) return String(v);
    return String(parseFloat(v.toFixed(6)));
  }

  function tokenize(src) {
    const t = []; let i = 0;
    while (i < src.length) {
      const c = src[i];
      if (/\s/.test(c)) { i++; continue; }
      if (/[0-9.]/.test(c)) {
        const m = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/i.exec(src.slice(i));
        if (!m) throw new Error("bad number at " + (i + 1));
        t.push({ k: "num", v: parseFloat(m[0]) }); i += m[0].length; continue;
      }
      if (c === '"' || c === "'") {
        const j = src.indexOf(c, i + 1);
        if (j < 0) throw new Error("unclosed string");
        t.push({ k: "str", v: src.slice(i + 1, j) }); i = j + 1; continue;
      }
      if (c === "&" && /^&H[0-9A-F]+/i.test(src.slice(i))) {
        const m = /^&H([0-9A-F]+)/i.exec(src.slice(i));
        t.push({ k: "num", v: parseInt(m[1], 16) }); i += m[0].length; continue;
      }
      if (/[A-Za-z_]/.test(c)) {
        const m = /^[A-Za-z_][A-Za-z0-9_]*[$%&!#]?/.exec(src.slice(i));
        const w = m[0].toUpperCase();
        if (["AND", "OR", "NOT", "XOR", "MOD"].includes(w)) t.push({ k: "op", v: w });
        else if (w === "TRUE" || w === "FALSE") t.push({ k: "num", v: w === "TRUE" ? -1 : 0 });
        else t.push({ k: "name", v: w });
        i += m[0].length; continue;
      }
      const two = src.slice(i, i + 2);
      if (["<>", "<=", ">=", "=="].includes(two)) { t.push({ k: "op", v: two === "==" ? "=" : two }); i += 2; continue; }
      if ("+-*/\\^=<>(),:".includes(c)) { t.push({ k: "op", v: c }); i++; continue; }
      throw new Error("unexpected '" + c + "' at " + (i + 1));
    }
    return t;
  }

  // Parses into a tree; ev() evaluates it against a name lookup.
  function parse(src) {
    const t = tokenize(src); let p = 0;
    const peek = () => t[p];
    const isOp = (v) => t[p] && t[p].k === "op" && t[p].v === v;
    const take = (v) => { if (!isOp(v)) throw new Error("expected '" + v + "'"); p++; };
    function bin(next, ops) {
      return function () {
        let a = next();
        while (t[p] && t[p].k === "op" && ops.includes(t[p].v)) { const o = t[p++].v; a = { op: o, a, b: next() }; }
        return a;
      };
    }
    const atom = () => {
      const k = peek();
      if (!k) throw new Error("expression ends too early");
      if (k.k === "num" || k.k === "str") { p++; return { lit: k.v }; }
      if (isOp("(")) { p++; const e = xor(); take(")"); return e; }
      if (k.k === "name") {
        p++;
        if (isOp("(")) {
          p++; const args = [];
          if (!isOp(")")) { args.push(xor()); while (isOp(",")) { p++; args.push(xor()); } }
          take(")");
          if (!FUNCS[k.v]) throw new Error("unknown function " + k.v);
          return { fn: k.v, args };
        }
        return { name: k.v };
      }
      throw new Error("unexpected '" + k.v + "'");
    };
    const pow = () => { const a = atom(); if (isOp("^")) { p++; return { op: "^", a, b: unary() }; } return a; };
    const unary = () => { if (isOp("-")) { p++; return { op: "neg", a: unary() }; } if (isOp("+")) { p++; return unary(); } return pow(); };
    const mul = bin(unary, ["*", "/"]);
    const idiv = bin(mul, ["\\"]);
    const mod = bin(idiv, ["MOD"]);
    const add = bin(mod, ["+", "-"]);
    const rel = bin(add, ["=", "<>", "<", ">", "<=", ">="]);
    const not = () => { if (isOp("NOT")) { p++; return { op: "NOT", a: not() }; } return rel(); };
    const and = bin(not, ["AND"]);
    const or = bin(and, ["OR"]);
    const xor = bin(or, ["XOR"]);
    const e = xor();
    if (p < t.length) throw new Error("unexpected '" + t[p].v + "'");
    return e;
  }

  function ev(n, look) {
    if ("lit" in n) return n.lit;
    if ("name" in n) return look(n.name);
    if ("fn" in n) return FUNCS[n.fn](...n.args.map((x) => ev(x, look)));
    const a = ev(n.a, look);
    switch (n.op) {
      case "neg": return -num(a);
      case "NOT": return bool(!truthy(a));
    }
    const b = ev(n.b, look);
    switch (n.op) {
      case "+": return typeof a === "string" || typeof b === "string" ? str(a) + str(b) : a + b;
      case "-": return num(a) - num(b);
      case "*": return num(a) * num(b);
      case "/": return num(a) / num(b);
      case "\\": return Math.trunc(Math.round(num(a)) / Math.round(num(b)));
      case "MOD": { const x = Math.round(num(a)), y = Math.round(num(b)); return x % y; }
      case "^": return Math.pow(num(a), num(b));
      case "=": return bool(cmp(a, b) === 0);
      case "<>": return bool(cmp(a, b) !== 0);
      case "<": return bool(cmp(a, b) < 0);
      case ">": return bool(cmp(a, b) > 0);
      case "<=": return bool(cmp(a, b) <= 0);
      case ">=": return bool(cmp(a, b) >= 0);
      case "AND": return bool(truthy(a) && truthy(b));
      case "OR": return bool(truthy(a) || truthy(b));
      case "XOR": return bool(truthy(a) !== truthy(b));
    }
    throw new Error("bad operator " + n.op);
  }
  function cmp(a, b) {
    if (typeof a === "number" && typeof b === "number") return a < b ? -1 : a > b ? 1 : 0;
    a = str(a); b = str(b); return a < b ? -1 : a > b ? 1 : 0;
  }

  // statements: NAME = expr [: NAME = expr ...]
  function parseStatements(src) {
    return src.split(":").map((s) => s.trim()).filter(Boolean).map((s) => {
      const m = /^([A-Za-z_][A-Za-z0-9_]*[$%&!#]?)\s*=(?!=)\s*(.+)$/.exec(s);
      if (!m) throw new Error("not an assignment: " + s);
      return { name: m[1].toUpperCase(), expr: parse(m[2]) };
    });
  }

  const api = { tokenize, parse, ev, parseStatements, fmt, truthy, FUNCS };
  if (typeof module !== "undefined" && module.exports) { module.exports = api; return; }

  // ------------------------------------------------------------------ the page
  const HOST = Object.assign({ vars: { W: 320, H: 200 } }, window.UX_HOST || {});
  const store = new Map();     // NAME -> value
  const defaults = new Map();
  const order = [];
  const events = [];
  const errors = [];
  let form;

  function look(name) {
    if (store.has(name)) return store.get(name);
    if (name in HOST.vars) return HOST.vars[name];
    throw new Error("unknown name " + name);
  }
  function evalSrc(src, where) {
    try { return ev(parse(src), look); }
    catch (e) { errors.push(where + ": " + e.message + " in [" + src + "]"); return 0; }
  }
  function setValue(name, v) {
    name = name.toUpperCase();
    if (!store.has(name)) order.push(name);
    store.set(name, v);
  }
  function numeric(s) { return s !== "" && !isNaN(Number(s)) ? Number(s) : s; }

  function readInput(el) {
    const type = (el.getAttribute("type") || "").toLowerCase();
    if (el.tagName === "INPUT" && type === "checkbox") return bool(el.checked);
    if (el.tagName === "INPUT" && (type === "range" || type === "number")) return num(el.value);
    if (el.tagName === "INPUT" && type === "hidden") return numeric(el.value);
    if (el.tagName === "INPUT" && type === "file") return el.files && el.files.length ? Array.from(el.files).map((f) => f.name).join("|") : "";
    return el.value;
  }
  function named(sel) { return Array.from(form.querySelectorAll(sel)).filter((el) => el.getAttribute("name")); }

  function collect() {
    for (const el of named("input, select, textarea")) {
      const name = el.getAttribute("name");
      if ((el.getAttribute("type") || "").toLowerCase() === "radio") {
        if (!store.has(name.toUpperCase())) setValue(name, "");
        if (el.checked) setValue(name, numeric(el.value));
      } else setValue(name, readInput(el));
    }
    for (const g of named("[role=segmented]")) {
      const on = g.querySelector("button.ux-pressed");
      setValue(g.getAttribute("name"), on ? numeric(on.value || on.textContent.trim()) : "");
    }
    for (const b of named("button[toggle]")) setValue(b.getAttribute("name"), bool(b.classList.contains("ux-pressed")));
    for (const t of named("tabs")) {
      const on = t.querySelector(":scope > tab.ux-active");
      setValue(t.getAttribute("name"), on ? on.getAttribute("label") : "");
    }
  }

  function writeInputs() {     // store -> widgets (after reset / statements)
    for (const el of named("input, select, textarea")) {
      const name = el.getAttribute("name").toUpperCase(); if (!store.has(name)) continue;
      const v = store.get(name), type = (el.getAttribute("type") || "").toLowerCase();
      if (type === "checkbox") el.checked = truthy(v);
      else if (type === "radio") el.checked = str(v) === el.value;
      else if (type !== "file") el.value = str(v);
    }
    for (const g of named("[role=segmented]")) {
      const v = str(store.get(g.getAttribute("name").toUpperCase()));
      for (const b of g.querySelectorAll("button")) b.classList.toggle("ux-pressed", (b.value || b.textContent.trim()) === v);
    }
    for (const b of named("button[toggle]")) b.classList.toggle("ux-pressed", truthy(store.get(b.getAttribute("name").toUpperCase())));
    for (const t of named("tabs")) activateTab(t, str(store.get(t.getAttribute("name").toUpperCase())));
  }

  // {expr} templates in text nodes and attributes
  const textTpl = [], attrTpl = [];
  const SKIP_ATTR = ["show-if", "enable-if", "checked-if", "value-if", "on-click", "on-change", "style"];
  function findTemplates() {
    const w = document.createTreeWalker(form, NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) if (!/^(STYLE|SCRIPT)$/.test(n.parentNode.nodeName) && /\{[^}]+\}/.test(n.nodeValue)) textTpl.push({ node: n, src: n.nodeValue });
    for (const el of form.querySelectorAll("*"))
      for (const a of Array.from(el.attributes))
        if (!SKIP_ATTR.includes(a.name) && /\{[^}]+\}/.test(a.value)) attrTpl.push({ el, name: a.name, src: a.value });
  }
  const fill = (src, where) => src.replace(/\{([^}]+)\}/g, (_, e) => str(evalSrc(e, where)));

  function refresh() {
    errors.length = 0;
    for (const t of textTpl) t.node.nodeValue = fill(t.src, "text");
    for (const t of attrTpl) {
      t.el.setAttribute(t.name, fill(t.src, t.name));
      if (t.name === "max" || t.name === "min") t.el.value = t.el.value;   // re-clamp a range
    }
    for (const el of form.querySelectorAll("[show-if]")) el.classList.toggle("ux-hidden", !truthy(evalSrc(el.getAttribute("show-if"), "show-if")));
    for (const el of form.querySelectorAll("[enable-if]")) {
      const on = truthy(evalSrc(el.getAttribute("enable-if"), "enable-if"));
      el.disabled = !on; el.classList.toggle("ux-disabled", !on);
    }
    for (const fs of form.querySelectorAll("fieldset[disabled]")) for (const el of fs.querySelectorAll("input, select, textarea, button")) el.disabled = true;
    panel();
  }

  function log(type, target, extra) {
    events.push(type + " " + target + (extra ? " " + extra : ""));
    if (events.length > 14) events.shift();
  }
  function targetName(el) {
    return (el.getAttribute("name") || el.id || el.getAttribute("action") || el.textContent.trim() || el.tagName).toUpperCase();
  }

  function runStatements(el, attr) {
    try { for (const s of parseStatements(el.getAttribute(attr))) setValue(s.name, ev(s.expr, look)); writeInputs(); }
    catch (e) { errors.push(attr + ": " + e.message); }
  }

  function onChange(el) {
    const o = el.closest && el.closest("[on-change]");
    if (o) { runStatements(o, "on-change"); collect(); refresh(); }
  }

  // ------------------------------------------------------------------ windows
  let zc = 0;
  const winOff = (w, a) => ["off", "false", "0", "no"].includes((w.getAttribute(a) || "").toLowerCase());
  function winRaise(w) {
    for (const o of document.querySelectorAll(".ux-win-front")) o.classList.remove("ux-win-front");
    w.classList.add("ux-win-front");
    w.style.zIndex = (w.hasAttribute("modal") ? 800 : 10) + (++zc % 390) * (w.hasAttribute("modal") ? 2 : 1);
    if (w._backdrop) w._backdrop.style.zIndex = Number(w.style.zIndex) - 1;
  }
  function winShown(w) { return w.tagName === "DIALOG" ? w.hasAttribute("open") : !w.hasAttribute("closed"); }
  function winShow(w, show) {
    if (w.tagName === "DIALOG") w.toggleAttribute("open", show); else w.toggleAttribute("closed", !show);
    if (w._backdrop) w._backdrop.hidden = !show;
    if (show) {
      if (!w._placed) { // x / y, else centred in the window
        const r = w.getBoundingClientRect();
        w.style.left = (w.hasAttribute("x") ? num(w.getAttribute("x")) : Math.max(0, (innerWidth - r.width) / 2)) + "px";
        w.style.top = (w.hasAttribute("y") ? num(w.getAttribute("y")) : Math.max(0, (innerHeight - r.height) / 2)) + "px";
        w._placed = true;
      }
      winRaise(w);
    }
  }
  function winClose(w, why) { winShow(w, false); log("CLOSE", (w.id || "WINDOW").toUpperCase(), why ? "= " + why : ""); }
  function windows() {
    for (const w of form.querySelectorAll("panel, dialog")) {
      const bar = document.createElement("div"); bar.className = "ux-win-bar";
      const tt = document.createElement("span"); tt.className = "ux-win-title"; tt.textContent = w.getAttribute("title") || "";
      bar.appendChild(tt); w.removeAttribute("title");
      if (!winOff(w, "closable")) {
        const x = document.createElement("button"); x.type = "button"; x.className = "ux-win-close"; x.textContent = "x"; x.tabIndex = -1;
        x.addEventListener("click", (e) => { e.stopPropagation(); winClose(w); });
        bar.appendChild(x);
      }
      const body = document.createElement("div"); body.className = "ux-win-body";
      while (w.firstChild) body.appendChild(w.firstChild);
      w.append(bar, body);
      for (const a of ["width", "height"]) if (w.hasAttribute(a)) w.style[a] = isNaN(w.getAttribute(a)) ? w.getAttribute(a) : w.getAttribute(a) + "px";
      if (w.hasAttribute("resizable") ? !winOff(w, "resizable") : w.tagName === "PANEL") w.classList.add("ux-win-resizable");
      if (w.tagName === "DIALOG" && w.hasAttribute("modal") && !winOff(w, "modal")) {
        w._backdrop = document.createElement("div"); w._backdrop.className = "ux-backdrop"; w._backdrop.hidden = true;
        w.parentNode.insertBefore(w._backdrop, w);
      }
      w.addEventListener("mousedown", () => winRaise(w));
      bar.addEventListener("dblclick", () => w.classList.toggle("ux-win-min"));
      bar.addEventListener("mousedown", (e) => { // drag by the bar, 40 px of it kept in the window
        if (e.button !== 0 || e.target.closest(".ux-win-close") || winOff(w, "movable")) return;
        const x0 = e.clientX, y0 = e.clientY, l0 = w.offsetLeft, t0 = w.offsetTop;
        const mv = (m) => {
          w.style.left = Math.min(Math.max(l0 + m.clientX - x0, 40 - w.offsetWidth), innerWidth - 40) + "px";
          w.style.top = Math.min(Math.max(t0 + m.clientY - y0, 0), innerHeight - bar.offsetHeight) + "px";
        };
        const up = () => { removeEventListener("mousemove", mv); removeEventListener("mouseup", up); };
        addEventListener("mousemove", mv); addEventListener("mouseup", up); e.preventDefault();
      });
      w._placed = false;
      if (winShown(w)) winShow(w, true);
    }
    document.addEventListener("keydown", (e) => { // Esc: the modal dialog on top closes
      if (e.key !== "Escape") return;
      const top = Array.from(form.querySelectorAll("dialog[modal][open]")).sort((a, b) => b.style.zIndex - a.style.zIndex)[0];
      if (top) winClose(top);
    });
  }

  function doAction(el) {
    const action = (el.getAttribute("action") || el.getAttribute("type") || "").toLowerCase();
    if (el.hasAttribute("on-click")) runStatements(el, "on-click");
    const w = el.closest("panel, dialog"); // (in a window: submit / cancel / close close it, not the form)
    if (w && ["submit", "cancel", "close"].includes(action)) {
      log(action.toUpperCase(), targetName(el));
      winClose(w, targetName(el));
      return;
    }
    switch (action) {
      case "reset":
        for (const [k, v] of defaults) store.set(k, v);
        writeInputs(); log("RESET", form.id || "FORM"); break;
      case "submit": log("SUBMIT", form.id || "FORM", "-> UX_run% = UX_OK"); break;
      case "cancel": log("CANCEL", form.id || "FORM", "-> UX_run% = UX_CANCEL"); break;
      case "close": log("CLOSE", form.id || "FORM"); break;
      case "": case "button": log("CLICK", targetName(el)); break;
      default: log("ACTION", el.getAttribute("action"), "-> UX_host_action"); break;
    }
  }

  function activateTab(t, label) {
    const tabs = Array.from(t.querySelectorAll(":scope > tab"));
    let found = tabs.find((x) => x.getAttribute("label") === label) || tabs[0];
    tabs.forEach((x) => x.classList.toggle("ux-active", x === found));
    t.querySelectorAll(":scope > .ux-tabbar > button").forEach((b) => b.classList.toggle("ux-pressed", b.textContent === (found && found.getAttribute("label"))));
  }

  function keyName(e) {
    const k = e.key.length === 1 ? e.key.toLowerCase() : e.key.toLowerCase().replace("arrow", "");
    if (["control", "shift", "alt", "meta"].includes(k)) return null;
    return (e.ctrlKey ? "ctrl+" : "") + (e.altKey ? "alt+" : "") + (e.shiftKey ? "shift+" : "") + k;
  }

  function panel() {
    let p = document.getElementById("ux-kit");
    if (!p) {
      p = document.createElement("div"); p.id = "ux-kit"; document.body.appendChild(p);
      p.addEventListener("click", (e) => { if (e.target.dataset.kit === "hide") { p.dataset.min = p.dataset.min ? "" : "1"; panel(); } });
    }
    const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");
    if (p.dataset.min) { p.innerHTML = '<button data-kit="hide">VALUES</button>'; return; }
    let h = '<button data-kit="hide">HIDE</button> <b>UX_values$</b> (' + esc(form.id || "FORM") + ")\n";
    for (const k of order) h += esc(k) + "=" + esc(str(store.get(k))) + "\n";
    if (errors.length) h += "\n<b>ERRORS</b>\n" + errors.map((e) => '<span class="ux-kit-err">' + esc(e) + "</span>").join("\n") + "\n";
    h += "\n<b>EVENTS</b>\n" + events.map(esc).join("\n");
    p.innerHTML = h;
  }

  function init() {
    form = document.querySelector("form") || document.body;
    form.addEventListener("submit", (e) => e.preventDefault());

    // tabs: a bar of buttons from <tab label>
    for (const t of form.querySelectorAll("tabs")) {
      const bar = document.createElement("div"); bar.className = "ux-tabbar";
      for (const tab of t.querySelectorAll(":scope > tab")) {
        const b = document.createElement("button"); b.type = "button"; b.textContent = tab.getAttribute("label") || "TAB";
        b.addEventListener("click", () => { activateTab(t, b.textContent); changed(t, "CHANGE"); });
        bar.appendChild(b);
      }
      t.insertBefore(bar, t.firstChild); activateTab(t, "");
    }
    // segmented: the first pressed / the one matching value=
    for (const g of form.querySelectorAll("[role=segmented]")) {
      const btns = Array.from(g.querySelectorAll("button"));
      const want = g.getAttribute("value");
      (btns.find((b) => (b.value || b.textContent.trim()) === want) || btns[0])?.classList.add("ux-pressed");
      for (const b of btns) b.addEventListener("click", () => { btns.forEach((x) => x.classList.toggle("ux-pressed", x === b)); changed(g, "CHANGE"); });
    }
    for (const b of form.querySelectorAll("button")) {
      if (!b.getAttribute("type")) b.type = "button";
      if (b.hasAttribute("toggle")) b.addEventListener("click", () => { b.classList.toggle("ux-pressed"); changed(b, "CHANGE"); });
      else if (!b.closest("[role=segmented]") && !b.closest(".ux-tabbar")) b.addEventListener("click", () => { doAction(b); collect(); refresh(); });
    }
    for (const k of form.querySelectorAll("input[type=key]")) {
      k.readOnly = true;
      k.addEventListener("keydown", (e) => { const n = keyName(e); if (!n) return; e.preventDefault(); k.value = n; changed(k, "CHANGE"); });
    }
    // on-change= runs at every step (a slider dragged, each letter typed), after the value is stored, as in UX;
    // the browser's own change event comes only at the end (and after input: the statements would run twice)
    form.addEventListener("input", (e) => { changed(e.target, "INPUT"); onChange(e.target); });
    form.addEventListener("change", (e) => changed(e.target, "CHANGE"));
    for (const c of form.querySelectorAll("canvas")) { c.width = c.getAttribute("width") || 64; c.height = c.getAttribute("height") || 64; }

    // popup menus: menu="ID" opens <menu id> under the element, contextmenu="ID" at the mouse;
    // an item: CLICK (check / radio items flip), a click outside or Esc closes it
    const closeMenus = () => { for (const m of form.querySelectorAll("menu[id].ux-open")) m.classList.remove("ux-open"); };
    const openMenu = (m, x, y) => { closeMenus(); m.style.left = x + "px"; m.style.top = y + "px"; m.classList.add("ux-open"); };
    for (const m of form.querySelectorAll("menu[id]")) document.body.appendChild(m); // (positioned in the page)
    document.addEventListener("click", (e) => {
      const o = e.target.closest && e.target.closest("[menu]");
      const m = o && document.getElementById(o.getAttribute("menu"));
      if (m) { const r = o.getBoundingClientRect(); openMenu(m, r.left + scrollX, r.bottom + scrollY); e.stopPropagation(); return; }
      const li = e.target.closest && e.target.closest("menu[id] li");
      if (li && !li.hasAttribute("disabled")) {
        const ty = li.getAttribute("type"), nm = (li.getAttribute("name") || li.textContent.trim()).toUpperCase();
        if (ty === "checkbox") li.toggleAttribute("checked");
        if (ty === "radio") for (const r of li.closest("menu[id]").querySelectorAll("li[type=radio]")) r.toggleAttribute("checked", r === li || (r.getAttribute("name") !== li.getAttribute("name") && r.hasAttribute("checked")));
        log("CLICK", nm, ty ? "= " + (ty === "radio" ? li.getAttribute("value") : li.hasAttribute("checked") ? "-1" : "0") : "");
      }
      if (!(e.target.closest && e.target.closest("menu[id] menu[label]"))) closeMenus();
    });
    document.addEventListener("contextmenu", (e) => {
      const o = e.target.closest && e.target.closest("[contextmenu]");
      const m = o && document.getElementById(o.getAttribute("contextmenu"));
      if (m) { e.preventDefault(); openMenu(m, e.pageX + 1, e.pageY + 1); }
    });
    document.addEventListener("keydown", (e) => { if (e.key === "Escape") closeMenus(); });
    // reorder="NAME": an item dragged by its .ux-grip: ORDER from to (here it is put there too)
    for (const box of form.querySelectorAll("[reorder]")) for (const g of box.querySelectorAll(".ux-grip")) {
      g.style.cursor = "move"; g.style.touchAction = "none";
      g.addEventListener("pointerdown", (e) => {
        const item = [...box.children].find((c) => c.contains(g)), from = [...box.children].indexOf(item) + 1;
        e.preventDefault(); g.setPointerCapture(e.pointerId);
        g.onpointerup = (u) => {
          g.onpointerup = null;
          const rest = [...box.children].filter((c) => c !== item);
          const to = 1 + rest.filter((c) => { const r = c.getBoundingClientRect(); return u.clientY > r.top + r.height / 2; }).length;
          if (to !== from) { box.insertBefore(item, rest[to - 1] || null); log("ORDER", box.getAttribute("reorder").toUpperCase(), from + " " + to); }
        };
      });
    }
    // TREE: a click on a node chooses it (a branch: opens / closes too)
    for (const t of form.querySelectorAll("tree")) {
      t.addEventListener("click", (e) => {
        const n = e.target.closest("node"); if (!n) return;
        if (n.querySelector(":scope > node")) n.toggleAttribute("open");
        for (const x of t.querySelectorAll("node.ux-sel")) x.classList.remove("ux-sel");
        n.classList.add("ux-sel");
        log("CHANGE", (t.getAttribute("name") || "TREE").toUpperCase(), "= " + (n.getAttribute("value") || n.getAttribute("label") || n.textContent.trim()));
      });
      const s0 = t.querySelector("node[selected]"); if (s0) s0.classList.add("ux-sel");
    }
    // TABLE sortable: a click on a header sorts by it (again: the other way)
    for (const tb of form.querySelectorAll("table[sortable]")) {
      for (const th of tb.querySelectorAll("th")) th.addEventListener("click", () => {
        const col = th.cellIndex, desc = th.dataset.dir === "asc";
        for (const h of tb.querySelectorAll("th")) delete h.dataset.dir;
        th.dataset.dir = desc ? "desc" : "asc";
        for (const body of tb.tBodies) {
          const rows = Array.from(body.rows);
          rows.sort((a, b) => { const x = a.cells[col]?.textContent.trim() || "", y = b.cells[col]?.textContent.trim() || "";
            const c = (isNaN(x) || isNaN(y)) ? x.localeCompare(y) : x - y; return desc ? -c : c; });
          for (const r of rows) body.appendChild(r);
        }
      });
    }

    windows();
    findTemplates();
    collect();
    for (const el of named("input, select, textarea")) {
      if (el.hasAttribute("default")) defaults.set(el.getAttribute("name").toUpperCase(), numeric(el.getAttribute("default")));
    }
    for (const k of order) if (!defaults.has(k)) defaults.set(k, store.get(k));
    refresh();
  }

  function changed(el, type) {
    if (el.closest && el.closest("#ux-kit")) return;
    collect();
    const name = el.getAttribute && el.getAttribute("name");
    if (name) log(type, name.toUpperCase(), "= " + str(store.get(name.toUpperCase())));
    refresh();
  }

  window.UX = Object.assign(api, {
    values: () => order.map((k) => k + "=" + str(store.get(k))).join("\n"),
    get: (n) => store.get(n.toUpperCase()),
    set: (n, v) => { setValue(n, v); writeInputs(); refresh(); },
    events: () => events.slice(),
    errors: () => errors.slice(),
  });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init); else init();
})();
