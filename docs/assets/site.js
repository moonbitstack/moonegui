/* moonegui documentation site host: one canvas, the engine draws and scrolls everything. */

(function () {
  "use strict";

  const root = document.documentElement;
  const THEME_KEY = "mng-theme-v1";
  const TZ_KEY = "mng-tz-v1";
  const LANG_KEY = "mng-lang-v1";
  const PAGE_FILE = { home: "index.html", guide: "guide.html", api: "api.html", showcase: "showcase.html" };

  let engine = null;
  let handle = 0;
  let canvas = null;
  let themeMode = "system";
  let themeTz = "UTC";
  let lang = "en";
  let envOpen = false;
  let zones = [];
  let stats = { version: "0.5.1", packages: "14", decls: "516" };
  const pressedKeys = new Set();

  /* ---------------- theme, language, time zone ---------------- */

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

  function readStats() {
    const out = { version: "0.5.1", packages: "14", decls: "516" };
    const meta = document.querySelector('meta[name="mng-stats"]');
    if (meta) {
      const parts = String(meta.getAttribute("content") || "").split("|");
      if (parts.length >= 3) {
        out.version = parts[0].trim() || out.version;
        out.packages = parts[1].trim() || out.packages;
        out.decls = parts[2].trim() || out.decls;
      }
    }
    return out;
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

  function computeZones() {
    let list = [];
    try {
      if (typeof Intl.supportedValuesOf === "function") {
        list = Intl.supportedValuesOf("timeZone");
      }
    } catch (_) {}
    if (!list.length) {
      list = [
        "UTC", "Asia/Shanghai", "Asia/Tokyo", "Asia/Seoul", "Asia/Singapore", "Asia/Kolkata",
        "Asia/Dubai", "Europe/London", "Europe/Paris", "Europe/Berlin", "Europe/Moscow",
        "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles",
        "America/Sao_Paulo", "Australia/Sydney", "Pacific/Auckland",
      ];
    }
    if (list.indexOf(themeTz) < 0) list.unshift(themeTz);
    zones = list;
  }

  function timeLabel() {
    try {
      return new Intl.DateTimeFormat("en-GB", {
        timeZone: themeTz, hour: "2-digit", minute: "2-digit", hour12: false,
      }).format(new Date());
    } catch (_) {
      return "--:--";
    }
  }

  function pageFile() {
    return PAGE_FILE[canvas && canvas.dataset.page] || "index.html";
  }

  function pushZones() {
    if (!engine || !handle) return;
    engine.set_zones(handle, zones.map((z) => z.replace(/_/g, " ")).join("\n"));
  }

  function pushChrome() {
    if (!engine || !handle) return;
    const idx = zones.indexOf(themeTz);
    const line = [
      pageFile(),
      lang,
      themeMode,
      envOpen ? "1" : "0",
      String(idx < 0 ? 0 : idx),
      String(zones.length),
      themeTz.replace(/_/g, " "),
      timeLabel(),
      stats.version,
      stats.packages,
      stats.decls,
      "0",
    ].join("\t");
    engine.set_chrome(handle, line);
  }

  function broadcastTheme() {
    const dark = resolveDark();
    root.dataset.theme = dark ? "dark" : "light";
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute("content", dark ? "#0e1212" : "#f3efe6");
    if (engine && handle) {
      engine.set_theme(handle, dark);
      pushChrome();
    }
  }

  function setThemeMode(mode, persist) {
    if (["system", "light", "dark", "scheduled"].indexOf(mode) < 0) return;
    themeMode = mode;
    if (persist !== false) {
      try {
        if (mode === "system") sessionStorage.removeItem(THEME_KEY);
        else sessionStorage.setItem(THEME_KEY, mode);
      } catch (_) {}
    }
    broadcastTheme();
  }

  function selectTimezone(index) {
    if (index < 0 || index >= zones.length) return;
    themeTz = zones[index];
    try { sessionStorage.setItem(TZ_KEY, themeTz); } catch (_) {}
    broadcastTheme();
  }

  function setEnvOpen(open) {
    envOpen = !!open;
    pushChrome();
  }

  function applyLanguage(next) {
    lang = next === "zh" ? "zh" : "en";
    root.lang = lang;
    try { sessionStorage.setItem(LANG_KEY, lang); } catch (_) {}
    pushChrome();
  }

  function initLanguage() {
    let saved = null;
    try { saved = sessionStorage.getItem(LANG_KEY); } catch (_) {}
    if (!saved) {
      const prefs = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || "en"];
      const first = String(prefs[0] || "en").toLowerCase();
      saved = first.indexOf("zh") === 0 ? "zh" : "en";
    }
    lang = saved === "zh" ? "zh" : "en";
    root.lang = lang;
  }

  /* ---------------- actions emitted by the engine ---------------- */

  function openExternal(url) {
    if (!/^https?:\/\//i.test(url)) return;
    const a = document.createElement("a");
    a.href = url;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    a.style.display = "none";
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
  }

  function copyText(text) {
    if (!text) return;
    const fallback = () => {
      const ta = document.createElement("textarea");
      ta.value = text;
      ta.setAttribute("readonly", "");
      ta.style.position = "fixed";
      ta.style.left = "-9999px";
      document.body.appendChild(ta);
      ta.select();
      try { document.execCommand("copy"); } catch (_) {}
      document.body.removeChild(ta);
    };
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).catch(fallback);
    } else {
      fallback();
    }
  }

  function handleAction(action) {
    const tab = action.indexOf("\t");
    const verb = tab >= 0 ? action.slice(0, tab) : action;
    const arg = tab >= 0 ? action.slice(tab + 1) : "";
    if (verb === "nav") {
      if (arg) location.href = arg;
    } else if (verb === "url") {
      openExternal(arg);
    } else if (verb === "env") {
      if (arg === "toggle") setEnvOpen(!envOpen);
      else if (arg === "open") setEnvOpen(true);
      else if (arg === "close") setEnvOpen(false);
    } else if (verb === "mode") {
      setThemeMode(arg);
    } else if (verb === "lang") {
      applyLanguage(lang === "zh" ? "en" : "zh");
    } else if (verb === "tz") {
      const idx = parseInt(arg, 10);
      if (!isNaN(idx)) selectTimezone(idx);
    } else if (verb === "copy") {
      if (engine && handle) copyText(engine.clipboard(handle));
    }
  }

  function drainActions() {
    if (!engine || !handle) return;
    const acts = engine.take_actions(handle);
    if (!acts) return;
    const lines = acts.split("\n");
    for (let i = 0; i < lines.length; i += 1) handleAction(lines[i]);
  }

  /* ---------------- input forwarding ---------------- */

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

  function localPoint(e) {
    const box = canvas.getBoundingClientRect();
    return [
      Math.round((e.clientX - box.left) * 100) / 100,
      Math.round((e.clientY - box.top) * 100) / 100,
    ];
  }

  function send(line) {
    if (engine && handle) engine.push_event(handle, line);
  }

  function initEvents() {
    canvas.addEventListener("pointermove", (e) => {
      const [x, y] = localPoint(e);
      send("m " + x + " " + y);
    });
    canvas.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      canvas.focus({ preventScroll: true });
      try { canvas.setPointerCapture(e.pointerId); } catch (_) {}
      const [x, y] = localPoint(e);
      send("d " + x + " " + y + " " + (e.button || 0) + " " + modsBits(e));
    });
    canvas.addEventListener("pointerup", (e) => {
      const [x, y] = localPoint(e);
      send("u " + x + " " + y + " " + (e.button || 0) + " " + modsBits(e));
      try { canvas.releasePointerCapture(e.pointerId); } catch (_) {}
    });
    canvas.addEventListener("pointercancel", () => send("g"));
    canvas.addEventListener("pointerleave", (e) => {
      if (e.pointerType === "mouse" && e.buttons === 0) send("g");
    });
    canvas.addEventListener("wheel", (e) => {
      e.preventDefault();
      const [x, y] = localPoint(e);
      send("m " + x + " " + y);
      const dx = Math.round((-e.deltaX / 16) * 100) / 100;
      const dy = Math.round((-e.deltaY / 16) * 100) / 100;
      send("s " + dx + " " + dy);
    }, { passive: false });
    canvas.addEventListener("contextmenu", (e) => e.preventDefault());

    document.addEventListener("keydown", (e) => {
      if (e.ctrlKey || e.metaKey || e.altKey) return;
      const token = keyToken(e);
      if (!token) return;
      const block = ["Space", "Tab", "Backspace", "Enter", "PageUp", "PageDown", "Home", "End", "Up", "Down", "Left", "Right"];
      if (block.indexOf(token) >= 0) e.preventDefault();
      send("kd " + token + " " + modsBits(e) + " " + (e.repeat ? 1 : 0));
      if (!e.repeat) pressedKeys.add(token);
    });
    document.addEventListener("keyup", (e) => {
      const token = keyToken(e);
      if (!token) return;
      pressedKeys.delete(token);
      send("ku " + token + " " + modsBits(e));
    });
    document.addEventListener("paste", (e) => {
      const text = e.clipboardData ? e.clipboardData.getData("text/plain") : "";
      if (!text) return;
      e.preventDefault();
      send("p " + text.replace(/\s+/g, " ").trim());
    });
    window.addEventListener("blur", () => {
      pressedKeys.clear();
      send("f 0");
    });
    window.addEventListener("focus", () => send("f 1"));
    window.addEventListener("resize", () => {});
  }

  /* ---------------- boot ---------------- */

  function showOffline() {
    const note = document.createElement("div");
    note.style.cssText = "position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding:24px;font-family:monospace;font-size:13px;text-align:center;color:var(--ink);background:var(--bg)";
    note.textContent = "The moonegui engine script is not available. Build docs/engine/moonegui.js and reload.";
    document.body.appendChild(note);
  }

  function loadData() {
    const page = (canvas && canvas.dataset.page) || "home";
    fetch(new URL("data/" + page + ".txt", document.baseURI))
      .then((r) => {
        if (!r.ok) throw new Error("status " + r.status);
        return r.text();
      })
      .then((text) => {
        if (!engine || !handle) return;
        engine.set_page_content(handle, text);
        const anchor = decodeURIComponent((location.hash || "").slice(1));
        if (anchor) engine.set_anchor(handle, anchor);
      })
      .catch((err) => {
        if (window.console && console.error) console.error("moonegui data load failed:", err);
      });
  }

  async function initEngine() {
    canvas = document.getElementById("mng-app");
    if (!canvas) return;
    canvas.tabIndex = 0;
    stats = readStats();
    try {
      engine = await import(new URL("engine/moonegui.js", document.baseURI).href);
      handle = engine.boot("mng-app", canvas.dataset.scene || "page-home");
    } catch (err) {
      showOffline();
      return;
    }
    if (!handle) {
      showOffline();
      return;
    }
    engine.set_theme(handle, resolveDark());
    let reduced = false;
    try { reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (_) {}
    engine.set_reduced(handle, reduced);
    initEvents();
    pushZones();
    pushChrome();
    loadData();
    try {
      window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
        if (themeMode === "system") broadcastTheme();
      });
      window.matchMedia("(prefers-reduced-motion: reduce)").addEventListener("change", () => {
        let r = false;
        try { r = window.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (_) {}
        engine.set_reduced(handle, r);
      });
    } catch (_) {}
    setInterval(() => {
      if (themeMode === "scheduled") broadcastTheme();
      else if (envOpen) pushChrome();
    }, 20000);
    if (document.fonts) {
      const refresh = () => {
        if (engine && handle) {
          if (engine.invalidate) engine.invalidate(handle);
          pushChrome();
        }
      };
      if (document.fonts.ready && document.fonts.ready.then) document.fonts.ready.then(refresh).catch(() => {});
      if (document.fonts.addEventListener) document.fonts.addEventListener("loadingdone", refresh);
    }
    let raf = 0;
    const frame = (ms) => {
      if (engine && handle) {
        try { engine.tick(handle, ms); } catch (err) {}
        drainActions();
        try {
          const cursor = engine.hot(handle) !== 0 ? "pointer" : "default";
          if (canvas.style.cursor !== cursor) canvas.style.cursor = cursor;
        } catch (_) {}
      }
      raf = window.requestAnimationFrame(frame);
    };
    raf = window.requestAnimationFrame(frame);
    window.addEventListener("pagehide", () => cancelAnimationFrame(raf), { once: true });
    canvas.focus({ preventScroll: true });
  }

  function init() {
    themeMode = loadThemeMode();
    themeTz = initialTz();
    computeZones();
    initLanguage();
    root.dataset.theme = resolveDark() ? "dark" : "light";
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute("content", resolveDark() ? "#0e1212" : "#f3efe6");
    initEngine();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
