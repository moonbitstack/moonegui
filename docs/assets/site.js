/* moonegui site behaviour: theme, language, overlay scroll rail, lab, engine host. */

(function () {
  "use strict";

  const root = document.documentElement;
  const THEME_KEY = "mng-theme-v1";
  const TZ_KEY = "mng-tz-v1";
  const LANG_KEY = "mng-lang-v1";

  const $ = (sel, scope) => (scope || document).querySelector(sel);
  const $$ = (sel, scope) => Array.from((scope || document).querySelectorAll(sel));

  /* ---------------- Overlay page scroll rail ---------------- */

  let railThumb = null;
  let railHeight = 0;
  let railViewport = 0;
  let railTotal = 0;

  function buildRail() {
    const rail = document.createElement("div");
    rail.className = "page-rail";
    rail.setAttribute("aria-hidden", "true");
    railThumb = document.createElement("div");
    railThumb.className = "page-rail-thumb";
    rail.appendChild(railThumb);
    document.body.appendChild(rail);

    let dragStartY = 0;
    let dragStartScroll = 0;

    railThumb.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      railThumb.setPointerCapture(e.pointerId);
      railThumb.classList.add("dragging");
      dragStartY = e.clientY;
      dragStartScroll = window.scrollY;
      const move = (ev) => {
        if (!railTotal || railTotal <= railViewport) return;
        const maxScroll = railTotal - railViewport;
        const travel = Math.max(1, railViewport - railThumb.offsetHeight);
        const dy = ev.clientY - dragStartY;
        window.scrollTo(0, Math.max(0, Math.min(maxScroll, dragStartScroll + (dy / travel) * maxScroll)));
      };
      const up = (ev) => {
        railThumb.classList.remove("dragging");
        try { railThumb.releasePointerCapture(ev.pointerId); } catch (_) {}
        window.removeEventListener("pointermove", move);
        window.removeEventListener("pointerup", up);
        window.removeEventListener("pointercancel", up);
      };
      window.addEventListener("pointermove", move);
      window.addEventListener("pointerup", up);
      window.addEventListener("pointercancel", up);
    });
  }

  function updateRail() {
    if (!railThumb) return;
    railViewport = window.innerHeight;
    railTotal = Math.max(root.scrollHeight, document.body.scrollHeight);
    const atTop = window.scrollY <= 2;
    root.classList.toggle("at-top", atTop);
    if (railTotal <= railViewport + 2) {
      railThumb.style.opacity = "0";
      railThumb.style.pointerEvents = "none";
      return;
    }
    railThumb.style.pointerEvents = "";
    railHeight = Math.max(40, Math.round((railViewport / railTotal) * railViewport));
    railThumb.style.height = railHeight + "px";
    const maxTop = Math.max(1, railTotal - railViewport);
    const top = Math.min(railViewport - railHeight, (window.scrollY / maxTop) * (railViewport - railHeight));
    railThumb.style.transform = "translateY(" + Math.max(0, top) + "px)";
    if (atTop) {
      railThumb.style.opacity = "";
    }
  }

  /* ---------------- Theme: system / light / dark / scheduled ---------------- */

  let themeMode = "system";
  let themeTz = "UTC";
  const themeListeners = [];

  function initialTz() {
    try {
      const saved = sessionStorage.getItem(TZ_KEY);
      if (saved) return saved;
    } catch (_) {}
    try {
      return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
    } catch (_) {
      return "UTC";
    }
  }

  function loadThemeMode() {
    try {
      const nav = performance.getEntriesByType && performance.getEntriesByType("navigation")[0];
      if (nav && nav.type === "reload") {
        sessionStorage.removeItem(THEME_KEY);
        return "system";
      }
      const saved = sessionStorage.getItem(THEME_KEY);
      if (saved && ["system", "light", "dark", "scheduled"].indexOf(saved) >= 0) return saved;
    } catch (_) {}
    return "system";
  }

  function hourInTz(tz) {
    try {
      const s = new Intl.DateTimeFormat("en-GB", { timeZone: tz, hour: "2-digit", hour12: false }).format(new Date());
      const h = parseInt(s, 10);
      return isNaN(h) ? new Date().getHours() : h % 24;
    } catch (_) {
      return new Date().getHours();
    }
  }

  function resolveDark() {
    if (themeMode === "light") return false;
    if (themeMode === "dark") return true;
    if (themeMode === "scheduled") {
      const h = hourInTz(themeTz);
      return h < 7 || h >= 19;
    }
    try {
      return window.matchMedia("(prefers-color-scheme: dark)").matches;
    } catch (_) {
      return false;
    }
  }

  const MODE_LABEL = { system: "AUTO", light: "LIGHT", dark: "DARK", scheduled: "SCHED" };

  function fillTimezones() {
    const sel = $("#env-tz");
    if (!sel) return;
    let zones = [];
    try {
      if (typeof Intl.supportedValuesOf === "function") {
        zones = Intl.supportedValuesOf("timeZone");
      }
    } catch (_) {}
    if (!zones.length) {
      zones = [
        "UTC", "Asia/Shanghai", "Asia/Tokyo", "Asia/Seoul", "Asia/Singapore", "Asia/Kolkata",
        "Asia/Dubai", "Europe/London", "Europe/Paris", "Europe/Berlin", "Europe/Moscow",
        "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles",
        "America/Sao_Paulo", "Australia/Sydney", "Pacific/Auckland",
      ];
    }
    if (zones.indexOf(themeTz) < 0) zones.unshift(themeTz);
    sel.textContent = "";
    zones.forEach((z) => {
      const opt = document.createElement("option");
      opt.value = z;
      opt.textContent = z.replace(/_/g, " ");
      if (z === themeTz) opt.selected = true;
      sel.appendChild(opt);
    });
  }

  function timeLabel() {
    try {
      const now = new Date();
      const hm = new Intl.DateTimeFormat("en-GB", { timeZone: themeTz, hour: "2-digit", minute: "2-digit", hour12: false }).format(now);
      return hm;
    } catch (_) {
      return "--:--";
    }
  }

  function paintThemeUi() {
    const dark = resolveDark();
    root.dataset.theme = dark ? "dark" : "light";
    const modeLabel = $("#env-mode-label");
    if (modeLabel) modeLabel.textContent = MODE_LABEL[themeMode] || "AUTO";
    $$(".env-mode").forEach((btn) => {
      btn.setAttribute("aria-pressed", btn.dataset.themeMode === themeMode ? "true" : "false");
    });
    const clock = $("#env-clock");
    if (clock) clock.textContent = timeLabel() + " · " + themeTz.replace(/_/g, " ");
    const tz = $("#env-tz");
    if (tz && tz.value !== themeTz) tz.value = themeTz;
    const meta = $('meta[name="theme-color"]');
    if (meta) meta.setAttribute("content", dark ? "#0e1212" : "#f3efe6");
    themeListeners.forEach((fn) => {
      try { fn(dark); } catch (_) {}
    });
  }

  function setThemeMode(mode, persist) {
    themeMode = mode;
    if (persist !== false) {
      try {
        if (mode === "system") sessionStorage.removeItem(THEME_KEY);
        else sessionStorage.setItem(THEME_KEY, mode);
      } catch (_) {}
    }
    paintThemeUi();
  }

  function initTheme() {
    themeMode = loadThemeMode();
    themeTz = initialTz();
    fillTimezones();
    paintThemeUi();

    const toggle = $("#env-toggle");
    const panel = $("#env-panel");
    const close = () => {
      if (panel) panel.hidden = true;
      if (toggle) toggle.setAttribute("aria-expanded", "false");
    };
    const open = () => {
      if (panel) panel.hidden = false;
      if (toggle) toggle.setAttribute("aria-expanded", "true");
    };
    if (toggle && panel) {
      toggle.addEventListener("click", (e) => {
        e.stopPropagation();
        if (panel.hidden) open();
        else close();
      });
      panel.addEventListener("click", (e) => e.stopPropagation());
      document.addEventListener("click", close);
      document.addEventListener("keydown", (e) => {
        if (e.key === "Escape") close();
      });
    }
    $$(".env-mode").forEach((btn) => {
      btn.addEventListener("click", () => setThemeMode(btn.dataset.themeMode || "system"));
    });
    const tzSel = $("#env-tz");
    if (tzSel) {
      tzSel.addEventListener("change", () => {
        themeTz = tzSel.value || "UTC";
        try { sessionStorage.setItem(TZ_KEY, themeTz); } catch (_) {}
        paintThemeUi();
      });
    }
    try {
      window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
        if (themeMode === "system") paintThemeUi();
      });
    } catch (_) {}
    setInterval(() => {
      if (themeMode === "scheduled") paintThemeUi();
      else {
        const clock = $("#env-clock");
        if (clock) clock.textContent = timeLabel() + " · " + themeTz.replace(/_/g, " ");
      }
    }, 20000);
  }

  /* ---------------- Language ---------------- */

  let lang = "en";

  function applyLanguage(next) {
    lang = next === "zh" ? "zh" : "en";
    root.lang = lang;
    $$("[data-en]").forEach((el) => {
      const zh = el.dataset.zh;
      el.textContent = lang === "zh" && typeof zh === "string" && zh.length ? zh : el.dataset.en;
    });
    const btn = $("#lang-btn");
    if (btn) {
      btn.textContent = lang === "zh" ? "EN" : "中文";
      btn.setAttribute("aria-label", lang === "zh" ? "Switch to English" : "切换到中文");
      btn.title = lang === "zh" ? "Switch to English" : "切换到中文";
    }
    try { sessionStorage.setItem(LANG_KEY, lang); } catch (_) {}
  }

  function initLanguage() {
    let saved = null;
    try { saved = sessionStorage.getItem(LANG_KEY); } catch (_) {}
    if (!saved) {
      const prefs = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || "en"];
      const first = String(prefs[0] || "en").toLowerCase();
      saved = first.indexOf("zh") === 0 ? "zh" : "en";
    }
    applyLanguage(saved);
    const btn = $("#lang-btn");
    if (btn) {
      btn.addEventListener("click", () => applyLanguage(lang === "zh" ? "en" : "zh"));
    }
  }

  /* ---------------- Presentation guards ---------------- */

  function initGuards() {
    document.addEventListener("dragstart", (e) => {
      const t = e.target;
      if (t && t.closest && t.closest("img, svg, canvas, a")) e.preventDefault();
    });
    document.addEventListener("keydown", (e) => {
      if (!(e.ctrlKey || e.metaKey) || e.key.toLowerCase() !== "a") return;
      const t = e.target;
      if (t && t.closest && t.closest("input, textarea, select, [contenteditable='true'], [contenteditable='']")) return;
      e.preventDefault();
      const pre = t && t.closest ? t.closest("pre") : null;
      if (pre) {
        const range = document.createRange();
        range.selectNodeContents(pre);
        const sel = window.getSelection();
        if (sel) {
          sel.removeAllRanges();
          sel.addRange(range);
        }
      }
    });
  }

  function initReveal() {
    const els = $$(".reveal");
    if (!els.length) return;
    let reduced = false;
    try { reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (_) {}
    if (reduced || typeof IntersectionObserver !== "function") {
      els.forEach((el) => el.classList.add("is-in"));
      return;
    }
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-in");
            io.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.08, rootMargin: "0px 0px -4% 0px" }
    );
    els.forEach((el) => io.observe(el));
  }

  function initCopyButtons() {
    $$(".copy-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        const plate = btn.closest(".code-plate");
        const pre = plate ? plate.querySelector("pre") : null;
        if (!pre) return;
        const text = pre.textContent || "";
        const done = () => {
          const prev = btn.textContent;
          btn.textContent = "COPIED";
          setTimeout(() => { btn.textContent = prev; }, 1400);
        };
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(done).catch(() => fallbackCopy(text, done));
        } else {
          fallbackCopy(text, done);
        }
      });
    });
  }

  function fallbackCopy(text, done) {
    const ta = document.createElement("textarea");
    ta.value = text;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.left = "-9999px";
    document.body.appendChild(ta);
    ta.select();
    try { document.execCommand("copy"); done(); } catch (_) {}
    document.body.removeChild(ta);
  }

  function initApiFilter() {
    const input = $("#api-filter");
    if (!input) return;
    const rows = $$(".decl-row");
    const pkgs = $$(".api-pkg");
    const count = $("#api-count");
    const empty = $("#api-empty");
    const total = rows.length;
    const filter = () => {
      const q = input.value.trim().toLowerCase();
      let shown = 0;
      rows.forEach((row) => {
        const hit = !q || row.textContent.toLowerCase().indexOf(q) >= 0;
        row.hidden = !hit;
        if (hit) shown += 1;
      });
      pkgs.forEach((pkg) => {
        const has = !!pkg.querySelector(".decl-row:not([hidden])");
        pkg.hidden = !has;
      });
      if (count) count.innerHTML = "<b>" + shown + "</b> / " + total + " declarations";
      if (empty) empty.hidden = shown > 0;
    };
    input.addEventListener("input", filter);
    const clear = $("#api-clear");
    if (clear) {
      clear.addEventListener("click", () => {
        input.value = "";
        filter();
        input.focus();
      });
    }
    filter();
  }

  /* ---------------- Guide table of contents ---------------- */

  function initTocSpy() {
    const links = $$(".toc a");
    if (!links.length || typeof IntersectionObserver !== "function") return;
    const steps = $$(".guide-step");
    const map = new Map();
    links.forEach((a) => {
      const id = (a.getAttribute("href") || "").replace("#", "");
      const step = id ? document.getElementById(id) : null;
      if (step) map.set(step, a);
    });
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            links.forEach((a) => a.classList.remove("active"));
            const a = map.get(entry.target);
            if (a) a.classList.add("active");
          }
        });
      },
      { rootMargin: "-20% 0px -65% 0px", threshold: 0 }
    );
    map.forEach((_, step) => io.observe(step));
  }

  /* ---------------- Lab workspace ---------------- */

  const LAB_SAMPLES = {
    html:
      '<section>\n' +
      '  <h1>Live Frame</h1>\n' +
      '  <p>An HTML subset compiled to a View tree and drawn by the interpreter.</p>\n' +
      '  <div style="flex-direction: row">\n' +
      '    <button class="accent" data-tag="10">Run</button>\n' +
      '    <button data-tag="11">Hold</button>\n' +
      '    <input type="checkbox" data-label="Auto" data-tag="12" checked />\n' +
      '  </div>\n' +
      '  <hr />\n' +
      '  <input type="text" value="Ada" placeholder="name" data-tag="13" />\n' +
      '  <input type="range" value="0.42" min="0" max="1" data-tag="14" />\n' +
      '</section>',
    dsl:
      'panel "Operator"\n' +
      '  heading "Live Frame"\n' +
      '  text "Indentation builds the same View tree."\n' +
      '  row\n' +
      '    button "Run" 10\n' +
      '    accent_button "Push" 11\n' +
      '    quiet_button "Hold" 12\n' +
      '  checkbox "Auto sync" 13 true\n' +
      '  slider 0.42 14\n' +
      '  edit "Ada" 15 "operator name"\n' +
      '  progress 0.62 "profile"',
  };

  const labState = { mode: "html", text: "", ready: false };
  let labEntry = null;

  function currentLabText() {
    const ta = $("#lab-source");
    return ta ? ta.value : labState.text;
  }

  function syncLab() {
    labState.text = currentLabText();
    if (labEntry && engineModule) {
      engineModule.set_source(labEntry.handle, labState.mode, labState.text);
    }
  }

  function setLabMode(mode, replaceWithSample) {
    labState.mode = mode === "dsl" ? "dsl" : "html";
    const ta = $("#lab-source");
    if (replaceWithSample && ta) {
      ta.value = LAB_SAMPLES[labState.mode];
    }
    $$(".lab-chip[data-lab-mode]").forEach((btn) => {
      btn.setAttribute("aria-pressed", btn.dataset.labMode === labState.mode ? "true" : "false");
    });
    const modeLabel = $("#lab-mode-label");
    if (modeLabel) modeLabel.textContent = labState.mode === "dsl" ? "VIEW DSL" : "HTML SUBSET";
    syncLab();
  }

  function initLabEditor() {
    const ta = $("#lab-source");
    if (!ta) return;
    labState.text = ta.value;
    ta.addEventListener("input", syncLab);
    ta.addEventListener("keydown", (e) => {
      if (e.key === "Tab" && !e.shiftKey) {
        e.preventDefault();
        const start = ta.selectionStart;
        const end = ta.selectionEnd;
        ta.value = ta.value.slice(0, start) + "  " + ta.value.slice(end);
        ta.selectionStart = ta.selectionEnd = start + 2;
        syncLab();
      }
    });
    $$(".lab-chip[data-lab-mode]").forEach((btn) => {
      btn.addEventListener("click", () => setLabMode(btn.dataset.labMode, false));
    });
    $$(".lab-chip[data-lab-sample]").forEach((btn) => {
      btn.addEventListener("click", () => setLabMode(btn.dataset.labSample, true));
    });
    setLabMode(labState.mode, false);
  }

  /* ---------------- Engine host ---------------- */

  let engineModule = null;
  const mounts = [];
  let activeEntry = null;
  const pressedKeys = new Map();

  function modsBits(e) {
    return (e.shiftKey ? 1 : 0) | (e.ctrlKey ? 2 : 0) | (e.altKey ? 4 : 0) | (e.metaKey ? 8 : 0);
  }

  function keyToken(e) {
    const k = e.key;
    if (k === " ") return "Space";
    const named = {
      ArrowLeft: "Left", ArrowRight: "Right", ArrowUp: "Up", ArrowDown: "Down",
      Enter: "Enter", Tab: "Tab", Backspace: "Backspace", Delete: "Delete",
      Escape: "Escape", Home: "Home", End: "End", PageUp: "PageUp", PageDown: "PageDown",
    };
    if (named[k]) return named[k];
    if (typeof k === "string" && k.length === 1) return "Char:" + k;
    return null;
  }

  function isFormTarget(target) {
    return !!(target && target.closest && target.closest("input, textarea, select, [contenteditable='true'], [contenteditable='']"));
  }

  function showEngineOffline() {
    $$(".engine-offline").forEach((el) => el.classList.add("show"));
  }

  function localPoint(canvas, e) {
    const box = canvas.getBoundingClientRect();
    const x = Math.round((e.clientX - box.left) * 100) / 100;
    const y = Math.round((e.clientY - box.top) * 100) / 100;
    return [x, y];
  }

  function attachCanvasEvents(entry) {
    const canvas = entry.canvas;
    const send = (line) => engineModule.push_event(entry.handle, line);

    canvas.addEventListener("pointermove", (e) => {
      const [x, y] = localPoint(canvas, e);
      send("m " + x + " " + y);
    });
    canvas.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      activeEntry = entry;
      try { canvas.focus({ preventScroll: true }); } catch (_) {}
      try { canvas.setPointerCapture(e.pointerId); } catch (_) {}
      const [x, y] = localPoint(canvas, e);
      send("d " + x + " " + y + " " + (e.button || 0) + " " + modsBits(e));
    });
    canvas.addEventListener("pointerup", (e) => {
      const [x, y] = localPoint(canvas, e);
      send("u " + x + " " + y + " " + (e.button || 0) + " " + modsBits(e));
      try { canvas.releasePointerCapture(e.pointerId); } catch (_) {}
    });
    canvas.addEventListener("pointercancel", () => send("g"));
    canvas.addEventListener("pointerleave", (e) => {
      if (e.pointerType === "mouse" && e.buttons === 0) send("g");
    });
    canvas.addEventListener("wheel", (e) => {
      e.preventDefault();
      const [x, y] = localPoint(canvas, e);
      send("m " + x + " " + y);
      const dx = Math.round((-e.deltaX / 16) * 100) / 100;
      const dy = Math.round((-e.deltaY / 16) * 100) / 100;
      send("s " + dx + " " + dy);
    }, { passive: false });
    canvas.addEventListener("contextmenu", (e) => e.preventDefault());
  }

  function attachGlobalInput() {
    document.addEventListener("keydown", (e) => {
      if (isFormTarget(e.target)) return;
      if (e.ctrlKey || e.metaKey || e.altKey) return;
      if (!activeEntry) return;
      const token = keyToken(e);
      if (!token) return;
      if (["Space", "Tab", "Left", "Right", "Up", "Down", "Backspace", "Enter"].indexOf(token) >= 0) {
        e.preventDefault();
      }
      engineModule.push_event(activeEntry.handle, "kd " + token + " " + modsBits(e) + " " + (e.repeat ? 1 : 0));
      if (!e.repeat) pressedKeys.set(token, activeEntry);
    });
    document.addEventListener("keyup", (e) => {
      const token = keyToken(e);
      if (!token) return;
      const entry = pressedKeys.get(token) || (!isFormTarget(e.target) && activeEntry ? activeEntry : null);
      pressedKeys.delete(token);
      if (entry && engineModule) {
        engineModule.push_event(entry.handle, "ku " + token + " " + modsBits(e));
      }
    });
    document.addEventListener("paste", (e) => {
      if (isFormTarget(e.target)) return;
      if (!activeEntry || !engineModule) return;
      const text = e.clipboardData ? e.clipboardData.getData("text/plain") : "";
      if (!text) return;
      e.preventDefault();
      engineModule.push_event(activeEntry.handle, "p " + text.replace(/\s+/g, " ").trim());
    });
    window.addEventListener("blur", () => {
      if (!engineModule) return;
      mounts.forEach((m) => engineModule.push_event(m.handle, "f 0"));
      pressedKeys.clear();
    });
    window.addEventListener("focus", () => {
      if (!engineModule) return;
      mounts.forEach((m) => engineModule.push_event(m.handle, "f 1"));
    });
  }

  function broadcastTheme(dark) {
    if (!engineModule) return;
    mounts.forEach((m) => engineModule.set_theme(m.handle, dark));
  }

  function broadcastReduced() {
    if (!engineModule) return;
    let reduced = false;
    try { reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (_) {}
    mounts.forEach((m) => engineModule.set_reduced(m.handle, reduced));
  }

  async function initEngine() {
    const canvases = $$("canvas[data-scene]");
    if (!canvases.length) return;
    try {
      engineModule = await import(new URL("engine/moonegui.js", document.baseURI).href);
    } catch (err) {
      showEngineOffline();
      return;
    }
    const dark = resolveDark();
    canvases.forEach((canvas) => {
      if (!canvas.id) canvas.id = "mng-" + canvas.dataset.scene;
      canvas.tabIndex = 0;
      let handle = 0;
      try {
        handle = engineModule.boot(canvas.id, canvas.dataset.scene || "home");
      } catch (err) {
        showEngineOffline();
        return;
      }
      if (!handle) return;
      engineModule.set_theme(handle, dark);
      const entry = { canvas, scene: canvas.dataset.scene || "home", handle };
      mounts.push(entry);
      if (entry.scene === "lab") labEntry = entry;
      attachCanvasEvents(entry);
    });
    if (!mounts.length) {
      showEngineOffline();
      return;
    }
    const typewriter = mounts.find((m) => m.scene === "typewriter");
    const home = mounts.find((m) => m.scene === "home");
    if (typewriter) activeEntry = typewriter;
    else if (home) activeEntry = null;
    attachGlobalInput();
    broadcastReduced();
    themeListeners.push(broadcastTheme);
    try {
      window.matchMedia("(prefers-reduced-motion: reduce)").addEventListener("change", broadcastReduced);
    } catch (_) {}
    if (labEntry) {
      labState.ready = true;
      syncLab();
    }
    // Clicking away from a home-page console releases keyboard capture so
    // the page keeps normal scrolling keys.
    document.addEventListener("pointerdown", (e) => {
      if (e.target && e.target.closest && e.target.closest("canvas[data-scene]")) return;
      if (home && !typewriter) activeEntry = null;
    }, true);

    let raf = 0;
    const frame = (ms) => {
      for (let i = 0; i < mounts.length; i += 1) {
        try {
          engineModule.tick(mounts[i].handle, ms);
        } catch (err) {
          // A failed frame must not stop the others from repainting.
        }
      }
      raf = window.requestAnimationFrame(frame);
    };
    raf = window.requestAnimationFrame(frame);
    window.addEventListener("pagehide", () => cancelAnimationFrame(raf), { once: true });
  }

  /* ---------------- Boot ---------------- */

  function init() {
    buildRail();
    initTheme();
    initLanguage();
    initGuards();
    initReveal();
    initCopyButtons();
    initApiFilter();
    initTocSpy();
    initLabEditor();

    const onScroll = () => updateRail();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    updateRail();
    setTimeout(updateRail, 400);
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(updateRail).catch(() => {});
    }

    initEngine();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
