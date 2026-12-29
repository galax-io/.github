/** Browser check for the theme menu over the Chrome DevTools Protocol. */

import { spawn } from 'node:child_process';
import { accessSync, constants, statSync } from 'node:fs';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { delimiter, extname, join, resolve, sep } from 'node:path';

const DIST_DIR = resolve(import.meta.dirname, '..', 'dist');
const CHROME_CANDIDATES = ['google-chrome', 'google-chrome-stable', 'chromium'];
const CHROME_MAC = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const TIMEOUT = { cmd: 15000, chrome: 20000, poll: 5000, overall: 240000 };
const LINE_SPLIT_RE = /\r?\n/;
const WHITESPACE_RE = /\s+/g;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.woff2': 'font/woff2',
};

const LOCALES = [
  ['en', '/', 'Theme', { system: 'System', light: 'Light', dark: 'Dark' }],
  ['ru', '/ru/', 'Тема', { system: 'Системная', light: 'Светлая', dark: 'Тёмная' }],
  ['es-es', '/es-es/', 'Tema', { system: 'Sistema', light: 'Claro', dark: 'Oscuro' }],
  ['es-ar', '/es-ar/', 'Tema', { system: 'Sistema', light: 'Claro', dark: 'Oscuro' }],
].map(([code, path, button, modes]) => ({ code, path, button, modes }));

const EN = LOCALES[0];
const MODES = ['system', 'light', 'dark'];
const THEMES = ['light', 'dark'];
const WIDTHS = [320, 390, 640, 641, 940, 941, 960, 1100, 1101, 1280];
const HIDDEN_WIDTHS = new Set([320, 390, 640, 941, 960, 1100]);
const BOUNDS_WIDTHS = new Set([320, 390, 641, 960, 1280]);
const KEYS = { Enter: ['keyDown', 13, '\r'], Tab: ['rawKeyDown', 9], Escape: ['rawKeyDown', 27] };
const SW = 'details.theme-switcher';
const SUMMARY = `${SW} > summary`;
const LANG_SW = 'details.lang-switcher';
const THEME_OPEN = `document.querySelector('${SW}')?.open`;
const LANG_OPEN = `document.querySelector('${LANG_SW}')?.open`;
const ON_SUMMARY = `document.activeElement === document.querySelector('${SUMMARY}')`;

const opposite = (t) => (t === 'light' ? 'dark' : 'light');
const themeIs = (t) => `document.documentElement.getAttribute('data-theme') === '${t}'`;
const modeIs = (m) => `document.documentElement.getAttribute('data-theme-mode') === '${m}'`;
const delay = (ms) => new Promise((ok) => setTimeout(ok, ms));
const mismatch = (f, a, e) => `${f}=${JSON.stringify(a)} expected ${JSON.stringify(e)}`;
const isDir = (p) => Boolean(statSync(p, { throwIfNoEntry: false })?.isDirectory());
const formatError = (e) =>
  (e instanceof Error ? e.message : String(e)).replace(WHITESPACE_RE, ' ').trim();

async function poll(fn, desc, ms = TIMEOUT.poll) {
  const end = Date.now() + ms;
  let left = ms;
  while (left >= 0) {
    const val = await fn();
    if (val) return val;
    left = end - Date.now();
    if (left <= 0) break;
    await delay(Math.min(50, left));
  }
  throw new Error(`timed out waiting for ${desc}`);
}

function findChrome() {
  const exec = (p) => {
    try {
      accessSync(p, constants.X_OK);
      return statSync(p).isFile();
    } catch {
      return false;
    }
  };
  const dirs = (process.env.PATH ?? '').split(delimiter).filter(Boolean);
  const inPath = (n) => dirs.map((d) => join(d, n)).find(exec) ?? null;
  const env = process.env.CHROME_BIN?.trim();
  if (env) {
    const hit = env.includes(sep) ? null : inPath(env);
    if (hit || exec(env)) return hit ?? env;
  }
  return CHROME_CANDIDATES.map(inPath).find(Boolean) ?? (exec(CHROME_MAC) ? CHROME_MAC : null);
}

async function runEach(items, labelOf, fn) {
  const errs = [];
  const uniq = new Set();
  for (const item of items) {
    try {
      await fn(item);
    } catch (e) {
      const msg = formatError(e);
      uniq.add(msg);
      errs.push(`[${labelOf(item)}] ${msg}`);
    }
  }
  if (errs.length > 0) throw new Error(uniq.size === 1 ? [...uniq][0] : errs.join(' | '));
}

function runPages(ctx, rows, fn) {
  return runEach(
    rows,
    (r) => r.label,
    async (r) => {
      await ctx.open(r.path ?? '/', r, (p) => fn(p, r));
    },
  );
}

async function startServer(distDir) {
  const server = createServer(async (req, res) => {
    try {
      const url = new URL(req.url ?? '/', 'http://127.0.0.1');
      if (url.pathname === '/__blank__') {
        res.writeHead(200, { 'Content-Type': MIME['.html'], 'Cache-Control': 'no-store' });
        res.end('<!doctype html><meta charset="utf-8"><title></title>');
        return;
      }
      const p = decodeURIComponent(url.pathname);
      let file = resolve(distDir, p.endsWith('/') ? `${p.slice(1)}index.html` : p.slice(1));
      if (file !== distDir && !file.startsWith(`${distDir}${sep}`)) {
        res.writeHead(403).end();
        return;
      }
      if (isDir(file)) file = join(file, 'index.html');
      const buf = await readFile(file);
      const ext = extname(file).toLowerCase();
      const ct = MIME[ext] ?? 'application/octet-stream';
      res.writeHead(200, { 'Content-Type': ct, 'Cache-Control': 'no-store' });
      const noModule = ext === '.html' && url.searchParams.get('nomodule') === '1';
      const body = noModule
        ? buf.toString('utf8').replaceAll('type="module"', 'type="disabled-module"')
        : buf;
      res.end(body);
    } catch (err) {
      res.writeHead(err?.code === 'ENOENT' || err?.code === 'ENOTDIR' ? 404 : 500).end();
    }
  });
  await new Promise((ok, fail) => server.once('error', fail).listen(0, '127.0.0.1', ok));
  const close = () => {
    server.closeAllConnections();
    return new Promise((ok) => server.close(() => ok()));
  };
  return { baseUrl: `http://127.0.0.1:${server.address().port}`, close };
}

async function connectCdp(wsUrl) {
  const ws = await new Promise((ok, fail) => {
    const s = new WebSocket(wsUrl);
    const t = setTimeout(() => {
      s.close();
      fail(new Error(`CDP connect timeout (${TIMEOUT.cmd}ms)`));
    }, TIMEOUT.cmd);
    const done = (fn, v) => {
      clearTimeout(t);
      fn(v);
    };
    s.addEventListener('open', () => done(ok, s), { once: true });
    s.addEventListener('error', () => done(fail, new Error('CDP failed')), { once: true });
  });
  let nextId = 1;
  const pending = new Map();
  const listeners = new Set();
  const failAll = (reason) => {
    for (const e of pending.values()) {
      clearTimeout(e.t);
      e.fail(new Error(`CDP ${reason} during ${e.method}`));
    }
    pending.clear();
  };
  ws.addEventListener('message', (ev) => {
    const msg = JSON.parse(String(ev.data));
    const e = msg.id !== undefined ? pending.get(msg.id) : null;
    if (e) {
      pending.delete(msg.id);
      clearTimeout(e.t);
      if (msg.error) e.fail(new Error(`CDP ${e.method}: ${msg.error.message}`));
      else e.ok(msg.result ?? {});
    } else if (msg.method) {
      for (const fn of listeners) {
        fn(msg.method, msg.params ?? {}, msg.sessionId);
      }
    }
  });
  ws.addEventListener('close', () => failAll('closed'));
  ws.addEventListener('error', () => failAll('error'));
  return {
    send(method, params = {}, sessionId = null, ms = TIMEOUT.cmd) {
      if (ws.readyState !== 1) return Promise.reject(new Error(`CDP closed: ${method}`));
      const id = nextId++;
      const body = sessionId ? { id, method, params, sessionId } : { id, method, params };
      return new Promise((ok, fail) => {
        const t = setTimeout(() => {
          pending.delete(id);
          fail(new Error(`CDP timeout (${ms}ms) for ${method}`));
        }, ms);
        pending.set(id, { ok, fail, t, method });
        ws.send(JSON.stringify(body));
      });
    },
    on(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
    close() {
      failAll('closed');
      ws.close();
    },
  };
}

async function startChrome(chromeBin) {
  const dir = await mkdtemp(join(tmpdir(), 'galaxio-theme-check-'));
  const args = [
    '--headless=new',
    '--no-sandbox',
    `--user-data-dir=${dir}`,
    '--remote-debugging-port=0',
    '--disable-background-networking',
    '--hide-scrollbars',
    '--no-first-run',
    '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1',
    'about:blank',
  ];
  let stderr = '';
  let dead = null;
  let cdp = null;
  const chrome = spawn(chromeBin, args, { stdio: ['ignore', 'ignore', 'pipe'] });
  chrome.stderr.on('data', (c) => {
    stderr = `${stderr}${c.toString('utf8')}`.slice(-4000);
  });
  chrome.once('error', (e) => {
    dead = e;
  });
  chrome.once('exit', (code, signal) => {
    dead = new Error(`Chrome exited (code=${code}, signal=${signal})`);
  });
  const waitExit = (ms) => {
    if (chrome.exitCode !== null || chrome.signalCode !== null) return Promise.resolve(true);
    return new Promise((ok) => {
      const t = setTimeout(() => ok(false), ms).unref();
      chrome.once('exit', () => {
        clearTimeout(t);
        ok(true);
      });
    });
  };
  const close = async () => {
    if (cdp) {
      await cdp.send('Browser.close', {}, null, 3000).catch(() => {});
      cdp.close();
    }
    if (chrome.exitCode === null && chrome.signalCode === null) {
      chrome.kill('SIGTERM');
      if (!(await waitExit(3000))) {
        chrome.kill('SIGKILL');
        await waitExit(2000);
      }
    }
    chrome.stderr.destroy();
    await rm(dir, { recursive: true, force: true }).catch(() => {});
  };
  try {
    const checkPort = async () => {
      if (dead) {
        const tail = stderr.trim();
        throw new Error(tail ? `${dead.message}: ${tail}` : dead.message);
      }
      const raw = await readFile(join(dir, 'DevToolsActivePort'), 'utf8').catch(() => '');
      const [p, wsPath] = raw.trim().split(LINE_SPLIT_RE);
      const port = Number.parseInt(p, 10);
      const path = wsPath?.trim();
      return port > 0 && path?.startsWith('/devtools/') ? `ws://127.0.0.1:${port}${path}` : null;
    };
    const wsUrl = await poll(checkPort, 'DevToolsActivePort', TIMEOUT.chrome);
    cdp = await poll(() => connectCdp(wsUrl).catch(() => null), 'CDP WebSocket', TIMEOUT.poll);
    return { cdp, close };
  } catch (err) {
    await close();
    throw err;
  }
}

function readThemeState(withStorage) {
  const sw = document.querySelector('details.theme-switcher');
  const sum = sw?.querySelector(':scope > summary');
  if (!sw) return { error: 'missing details.theme-switcher' };
  if (!sum) return { error: 'missing details.theme-switcher > summary' };
  let storage = null;
  if (withStorage) {
    try {
      storage = localStorage.getItem('galaxio-theme');
    } catch (e) {
      return { error: `localStorage error: ${e}` };
    }
  }
  const vis = (el) => el.checkVisibility({ opacityProperty: true, visibilityProperty: true });
  const svgs = [...sum.querySelectorAll('svg')].filter(vis);
  const all = [...sw.querySelectorAll('svg')];
  const root = document.documentElement;
  return {
    theme: root.getAttribute('data-theme'),
    mode: root.getAttribute('data-theme-mode'),
    storage,
    open: sw.open,
    title: sum.getAttribute('title'),
    ariaLabel: sum.getAttribute('aria-label'),
    // biome-ignore lint/performance/useDomNodeTextContent: checks rendered text
    summaryText: sum.innerText.trim(),
    svgs: svgs.length,
    orderOk:
      svgs.length === 2 &&
      svgs[0].getBoundingClientRect().left < svgs[1].getBoundingClientRect().left,
    icon: svgs[0]?.outerHTML ?? null,
    ariaHiddenOk: all.length >= 2 && all.every((e) => e.getAttribute('aria-hidden') === 'true'),
    options: [...sw.querySelectorAll('[data-theme-choice]')].map((el) => ({
      choice: el.getAttribute('data-theme-choice'),
      tag: el.tagName,
      // biome-ignore lint/performance/useDomNodeTextContent: checks rendered text
      text: (vis(el) ? el.innerText : el.textContent).trim(),
      visible: vis(el),
      current: el.getAttribute('aria-current'),
    })),
    moduleScripts: document.querySelectorAll('script[type="module"]').length,
  };
}

function expect(st, exp) {
  if (st.error) throw new Error(st.error);
  const errs = [];
  const eq = (label, a, b) => {
    if (a !== b) errs.push(mismatch(label, a, b));
  };
  for (const [k, label] of [
    ['theme', 'data-theme'],
    ['mode', 'data-theme-mode'],
    ['storage', 'storage'],
    ['title', 'summary title'],
    ['ariaLabel', 'summary aria-label'],
    ['open', 'menu open'],
  ]) {
    if (exp[k] !== undefined) eq(label, st[k], exp[k]);
  }
  if (exp.mode !== undefined && exp.ariaCurrent !== false) {
    const choices = st.options.map((o) => o.choice);
    if (st.options.length !== 3 || MODES.some((m) => !choices.includes(m))) {
      errs.push(mismatch('options', choices, MODES));
    } else {
      for (const o of st.options) {
        if (o.tag !== 'BUTTON') errs.push(`option ${o.choice} is <${o.tag}>`);
        if (o.choice === exp.mode) {
          eq(`option ${o.choice} aria-current`, o.current, 'true');
        } else if (o.current !== null) {
          errs.push(`option ${o.choice} unexpected aria-current=${JSON.stringify(o.current)}`);
        }
      }
    }
  }
  if (
    exp.summaryText !== undefined &&
    st.summaryText.toLowerCase() !== exp.summaryText.toLowerCase()
  ) {
    errs.push(mismatch('summary text', st.summaryText, exp.summaryText));
  }
  if (st.svgs !== 2) errs.push(`visible summary svg count=${st.svgs} expected 2`);
  else if (!st.orderOk) errs.push('summary mode icon is not before chevron');
  if (!st.ariaHiddenOk) errs.push('not all switcher svgs have aria-hidden="true"');
  if (exp.optionNames !== undefined) {
    for (const m of MODES) {
      const o = st.options.find((x) => x.choice === m);
      if (!o) continue;
      const text = exp.visibleOptions && !o.visible ? '' : o.text;
      eq(`option ${m} text`, text, exp.optionNames[m]);
    }
  }
  if (exp.icon !== undefined && st.icon !== exp.icon) errs.push('mode icon changed unexpectedly');
  if (exp.notIcon !== undefined && st.icon === exp.notIcon) errs.push('mode icon did not change');
  if (errs.length > 0) throw new Error(errs.join('; '));
}

async function openPage(ctx, path, opts, fn) {
  const { width = 1280, scheme = 'dark', storage, initScript, scriptsDisabled } = opts;
  const { cdp, baseUrl, sessions } = ctx;
  let browserContextId;
  let sessionId;
  try {
    ({ browserContextId } = await cdp.send('Target.createBrowserContext', {}));
    const { targetId } = await cdp.send('Target.createTarget', {
      url: 'about:blank',
      browserContextId,
    });
    ({ sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true }));
    const exceptions = [];
    sessions.set(sessionId, exceptions);
    const send = (m, p = {}, ms = TIMEOUT.cmd) => cdp.send(m, p, sessionId, ms);
    const load = async (method, params) => {
      let timer;
      let off = () => {};
      const done = new Promise((ok, fail) => {
        off = cdp.on((m, _p, sid) => {
          if (sid === sessionId && m === 'Page.loadEventFired') ok();
        });
        timer = setTimeout(() => fail(new Error('Page.loadEventFired timeout')), TIMEOUT.cmd);
      });
      done.catch(() => {});
      try {
        const res = await send(method, params);
        if (res?.errorText) throw new Error(`Navigation failed: ${res.errorText}`);
        await done;
      } finally {
        clearTimeout(timer);
        off();
      }
    };
    const page = {
      exceptions,
      send,
      async eval(fnOrExpr, ...args) {
        const ser = (a) => (a === undefined ? 'undefined' : JSON.stringify(a));
        const expression =
          typeof fnOrExpr === 'function' ? `(${fnOrExpr})(${args.map(ser).join(',')})` : fnOrExpr;
        const p = { expression, returnByValue: true, awaitPromise: true };
        const { result, exceptionDetails: ex } = await send('Runtime.evaluate', p);
        if (ex) throw new Error(ex.exception?.description ?? ex.text ?? 'Evaluation exception');
        return result?.value;
      },
      waitFor: (expr, desc = expr, ms = TIMEOUT.poll) => poll(() => page.eval(expr), desc, ms),
      async click(sel) {
        const getPt = (s) => {
          const r = document.querySelector(s)?.getBoundingClientRect();
          if (!r || r.width <= 0 || r.height <= 0) return { error: `cannot click ${s}` };
          return { x: r.left + r.width / 2, y: r.top + r.height / 2 };
        };
        const pt = await page.eval(getPt, sel);
        if (pt.error) throw new Error(pt.error);
        for (const ev of [
          { type: 'mouseMoved', button: 'none', buttons: 0 },
          { type: 'mousePressed', button: 'left', buttons: 1, clickCount: 1 },
          { type: 'mouseReleased', button: 'left', buttons: 0, clickCount: 1 },
        ]) {
          await send('Input.dispatchMouseEvent', { ...pt, ...ev });
        }
      },
      async press(key) {
        const [type, k, text] = KEYS[key];
        const base = { key, code: key, windowsVirtualKeyCode: k, nativeVirtualKeyCode: k };
        const down = text ? { type, ...base, text, unmodifiedText: text } : { type, ...base };
        await send('Input.dispatchKeyEvent', down);
        await send('Input.dispatchKeyEvent', { type: 'keyUp', ...base });
      },
      setWidth(w) {
        const p = { width: w, height: 800, deviceScaleFactor: 1, mobile: false };
        return send('Emulation.setDeviceMetricsOverride', p);
      },
      setScheme(value) {
        const features = [{ name: 'prefers-color-scheme', value }];
        return send('Emulation.setEmulatedMedia', { features });
      },
      reload: () => load('Page.reload', { ignoreCache: true }),
      frames() {
        const raf = 'new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))';
        return page.eval(raf);
      },
      state: (withStorage = true) => page.eval(readThemeState, withStorage),
      async choose(choice) {
        await page.click(SUMMARY);
        await page.waitFor(THEME_OPEN, 'theme menu open');
        await page.click(`${SW} [data-theme-choice="${choice}"]`);
        await page.waitFor(`!${THEME_OPEN} && ${modeIs(choice)}`, `theme choice "${choice}"`);
      },
    };
    for (const m of ['Page.enable', 'Runtime.enable', 'Network.enable', 'Page.bringToFront']) {
      await send(m);
    }
    await page.setWidth(width);
    await page.setScheme(scheme);
    if (storage !== undefined) {
      await load('Page.navigate', { url: `${baseUrl}/__blank__` });
      await page.eval((v) => localStorage.setItem('galaxio-theme', v), storage);
    }
    if (initScript) {
      const source = typeof initScript === 'function' ? `(${initScript})()` : initScript;
      await send('Page.addScriptToEvaluateOnNewDocument', { source });
    }
    if (scriptsDisabled) await send('Emulation.setScriptExecutionDisabled', { value: true });
    await load('Page.navigate', { url: `${baseUrl}${path}` });
    return await fn(page);
  } finally {
    const quiet = (m, p) => cdp.send(m, p, null, 5000).catch(() => {});
    if (sessionId) {
      sessions.delete(sessionId);
      await quiet('Target.detachFromTarget', { sessionId });
    }
    if (browserContextId) await quiet('Target.disposeBrowserContext', { browserContextId });
  }
}

const scenarios = [];
const check = (name, run) => scenarios.push({ name, run });

check('1. Empty storage, scheme light and scheme dark', async (ctx) => {
  const icons = {};
  const rows = THEMES.map((s) => ({ label: `scheme ${s}`, scheme: s }));
  await runPages(ctx, rows, async (p, { scheme }) => {
    const st = await p.state();
    expect(st, { theme: scheme, mode: 'system', storage: null, summaryText: 'System' });
    icons[scheme] = st.icon;
  });
  if (icons.light && icons.dark && icons.light !== icons.dark) {
    throw new Error('system mode icon differed between light and dark schemes');
  }
  if (icons.light) ctx.knownIcons.system = icons.light;
});

check('2. In system mode, change the emulated scheme', async (ctx) => {
  await ctx.open('/', { scheme: 'light' }, async (p) => {
    const base = { mode: 'system', storage: null, summaryText: 'System' };
    const init = await p.state();
    expect(init, { ...base, theme: 'light' });
    await p.eval('window.__noReload = 1');
    for (const scheme of ['dark', 'light']) {
      await p.setScheme(scheme);
      await p.waitFor(themeIs(scheme), `data-theme="${scheme}"`);
      if (!(await p.eval('window.__noReload === 1'))) throw new Error(`reloaded on ${scheme}`);
      expect(await p.state(), { ...base, theme: scheme, icon: init.icon });
    }
  });
});

check('3. Choose Light and Dark by mouse', async (ctx) => {
  const icons = {};
  const rows = THEMES.map((c) => ({ label: `choose ${c}`, scheme: opposite(c), choice: c }));
  await runPages(ctx, rows, async (p, { scheme: start, choice }) => {
    const init = await p.state();
    expect(init, { theme: start, mode: 'system', storage: null });
    icons.system ??= init.icon;
    await p.choose(choice);
    const chosen = await p.state();
    const lbl = EN.modes[choice];
    const base = { theme: choice, mode: choice, storage: choice, summaryText: lbl };
    const ariaLabel = `${EN.button}: ${lbl}`;
    expect(chosen, { ...base, ariaLabel, notIcon: init.icon, open: false });
    icons[choice] = chosen.icon;
    for (const s of [choice, start]) {
      await p.setScheme(s);
      await p.waitFor(`matchMedia('(prefers-color-scheme: ${s})').matches`, `scheme=${s}`);
      await p.frames();
    }
    expect(await p.state(), { ...base, icon: chosen.icon });
    await p.reload();
    expect(await p.state(), { ...base, icon: chosen.icon });
  });
  const n = new Set(MODES.map((m) => icons[m])).size;
  if (n !== 3) throw new Error(`expected 3 distinct mode icons, saw ${n}`);
  Object.assign(ctx.knownIcons, icons);
});

check('4. From Light and from Dark choose System', async (ctx) => {
  const rows = THEMES.map((s) => ({ label: `from ${s}`, scheme: opposite(s), storage: s }));
  await runPages(ctx, rows, async (p, { scheme, storage: seed }) => {
    expect(await p.state(), { theme: seed, mode: seed, storage: seed });
    await p.choose('system');
    const base = { mode: 'system', storage: null, summaryText: 'System' };
    expect(await p.state(), { ...base, theme: scheme, open: false });
    await p.setScheme(seed);
    await p.waitFor(themeIs(seed), `data-theme="${seed}"`);
    await p.reload();
    expect(await p.state(), { ...base, theme: seed });
  });
});

check('5. Seeded light, dark and garbage', async (ctx) => {
  const rows = [
    { label: 'seeded light', scheme: 'dark', storage: 'light', mode: 'light', theme: 'light' },
    { label: 'seeded dark', scheme: 'light', storage: 'dark', mode: 'dark', theme: 'dark' },
    { label: 'seeded garbage', scheme: 'light', storage: 'garbage', mode: 'system', flip: 'dark' },
  ];
  await runPages(ctx, rows, async (p, r) => {
    const st = await p.state();
    const theme = r.theme ?? r.scheme;
    const storage = r.flip ? undefined : r.storage;
    expect(st, { theme, mode: r.mode, storage, summaryText: EN.modes[r.mode] });
    ctx.knownIcons[r.mode] ??= st.icon;
    if (r.flip) {
      await p.setScheme(r.flip);
      await p.waitFor(themeIs(r.flip), `data-theme="${r.flip}"`);
      expect(await p.state(), { theme: r.flip, mode: 'system', summaryText: 'System' });
    }
  });
});

check('6. Four locales labels and attributes', async (ctx) => {
  const checkMark = async (p, mode) => {
    const others = MODES.filter((m) => m !== mode);
    const readBgs = (sw) => {
      const out = {};
      for (const el of document.querySelectorAll(`${sw} [data-theme-choice]`)) {
        out[el.getAttribute('data-theme-choice')] = getComputedStyle(el).backgroundColor;
      }
      return out;
    };
    let last = null;
    const ok = async () => {
      const bgs = await p.eval(readBgs, SW);
      last = bgs;
      const chosen = bgs[mode];
      const [a, b] = others.map((m) => bgs[m]);
      return Boolean(chosen && a && b && chosen !== a && chosen !== b && a === b);
    };
    try {
      await poll(ok, `visible mark for ${mode}`);
    } catch (e) {
      if (last && e instanceof Error && e.message.startsWith('timed out')) {
        throw new Error(`visible mark for ${mode}: ${JSON.stringify(last)}`);
      }
      throw e;
    }
  };
  const rows = LOCALES.map((l) => ({ ...l, label: l.code }));
  await runPages(ctx, rows, async (p, loc) => {
    const exp = (mode, extra) => ({
      mode,
      summaryText: loc.modes[mode],
      title: loc.button,
      ariaLabel: `${loc.button}: ${loc.modes[mode]}`,
      optionNames: loc.modes,
      ...extra,
    });
    expect(await p.state(), exp('system', { theme: 'dark', storage: null }));
    await p.click(SUMMARY);
    await p.waitFor(THEME_OPEN, 'theme menu open');
    expect(await p.state(), exp('system', { visibleOptions: true, open: true }));
    await checkMark(p, 'system');
    for (const mode of THEMES) {
      await p.click(`${SW} [data-theme-choice="${mode}"]`);
      await p.waitFor(`!${THEME_OPEN} && ${modeIs(mode)}`, `${loc.code} ${mode}`);
      expect(await p.state(), exp(mode, { theme: mode, storage: mode, open: false }));
      await p.click(SUMMARY);
      await p.waitFor(THEME_OPEN, 'theme menu open');
      const openExp = { theme: mode, storage: mode, visibleOptions: true, open: true };
      expect(await p.state(), exp(mode, openExp));
      await checkMark(p, mode);
    }
  });
});

check('7. Keyboard, outside click and menu mutual exclusion', async (ctx) => {
  const onOpt = (x = '') => {
    const a = 'document.activeElement';
    return `${a}?.matches('${SW} [data-theme-choice]${x}') && ${a}.dataset.themeChoice`;
  };
  const openByKey = async (p) => {
    if (!(await p.eval(`Boolean(document.querySelector('${SUMMARY}'))`))) {
      throw new Error(`missing ${SUMMARY}`);
    }
    await p.eval(`document.querySelector('${SUMMARY}').focus()`);
    await p.waitFor(ON_SUMMARY, 'focus on summary');
    await p.press('Enter');
    await p.waitFor(THEME_OPEN, 'menu open via Enter');
  };
  const sub = [];
  const add = (label, fn) => sub.push({ label, fn });
  add('keyboard choose', async (p) => {
    await openByKey(p);
    await p.press('Tab');
    let c = await p.waitFor(onOpt(), 'Tab to option');
    if (c === 'system') {
      await p.press('Tab');
      c = await p.waitFor(onOpt(':not([data-theme-choice="system"])'), 'second Tab');
    }
    await p.press('Enter');
    await p.waitFor(`!${THEME_OPEN} && ${modeIs(c)} && ${ON_SUMMARY}`, 'Enter choose');
    const st = await p.state();
    expect(st, { theme: c, mode: c, storage: c, summaryText: EN.modes[c], open: false });
  });
  add('escape closes', async (p) => {
    await openByKey(p);
    for (const tab of [false, true]) {
      if (tab) {
        await p.press('Enter');
        await p.waitFor(THEME_OPEN, 'reopen via Enter');
        await p.press('Tab');
        await p.waitFor(onOpt(), 'Tab to option');
      }
      await p.press('Escape');
      await p.waitFor(`!${THEME_OPEN} && ${ON_SUMMARY}`, 'Escape closes menu');
    }
  });
  add('click outside closes', async (p) => {
    await p.click(SUMMARY);
    await p.waitFor(THEME_OPEN, 'theme menu open');
    await p.click('h1.hero-headline');
    await p.waitFor(`!${THEME_OPEN} && ${modeIs('system')}`, 'outside click closes');
  });
  add('menu mutual exclusion', async (p) => {
    await p.click(`${LANG_SW} > summary`);
    await p.waitFor(LANG_OPEN, 'lang menu open');
    await p.click(SUMMARY);
    await p.waitFor(`${THEME_OPEN} && !${LANG_OPEN}`, 'theme menu closes lang');
    await p.click(`${LANG_SW} > summary`);
    await p.waitFor(`${LANG_OPEN} && !${THEME_OPEN}`, 'lang menu closes theme');
  });
  await runPages(ctx, sub, (p, { fn }) => fn(p));
});

check('8. Responsive layout across locales and widths', async (ctx) => {
  const inside = async (p, sel, locale, width) => {
    const err = await p.eval((s) => {
      const r = document.querySelector(s)?.getBoundingClientRect();
      const vw = window.innerWidth;
      if (!r || r.width <= 0 || r.height <= 0) return `${s} missing or invisible`;
      if (r.left < -0.01 || r.right > vw + 0.01) {
        return `${s} [${r.left.toFixed(1)}, ${r.right.toFixed(1)}] outside [0, ${vw}]`;
      }
      return '';
    }, sel);
    if (err) throw new Error(`${locale} at ${width}px: ${err}`);
  };
  const sameHeight = async (p, a, b) => {
    const checkHeights = (selA, selB) => {
      const ra = document.querySelector(selA)?.getBoundingClientRect();
      const rb = document.querySelector(selB)?.getBoundingClientRect();
      if (!ra || ra.width <= 0 || ra.height <= 0) return `${selA} missing or invisible`;
      if (!rb || rb.width <= 0 || rb.height <= 0) return `${selB} missing or invisible`;
      if (Math.abs(ra.height - rb.height) > 0.5) {
        return `${selA} ${ra.height.toFixed(2)}px != ${selB} ${rb.height.toFixed(2)}px`;
      }
      return '';
    };
    const err = await p.eval(checkHeights, a, b);
    if (err) throw new Error(err);
  };
  const closeAll = `for (const d of document.querySelectorAll('${LANG_SW}, ${SW}')) d.open = false`;
  const rows = LOCALES.map((l) => ({ ...l, label: l.code, width: WIDTHS[0] }));
  await runPages(ctx, rows, async (p, loc) => {
    await runEach(
      WIDTHS,
      (w) => `${w}px`,
      async (width) => {
        await p.setWidth(width);
        await p.waitFor(`window.innerWidth === ${width}`, `innerWidth=${width}`);
        await p.frames();
        const summaryText = HIDDEN_WIDTHS.has(width) ? '' : loc.modes.system;
        expect(await p.state(false), { mode: 'system', summaryText });
        await sameHeight(p, SUMMARY, `${LANG_SW} > summary`);
        if (!BOUNDS_WIDTHS.has(width)) return;
        await inside(p, '.topbar-inner', loc.code, width);
        await inside(p, '.topbar-actions', loc.code, width);
        try {
          for (const [trigger, openExpr, menuSel] of [
            [`${LANG_SW} > summary`, LANG_OPEN, `${LANG_SW} .lang-menu`],
            [SUMMARY, THEME_OPEN, `${SW} > :not(summary):not(script):not(style)`],
          ]) {
            await p.click(trigger);
            await p.waitFor(openExpr, `${menuSel} open`);
            await inside(p, menuSel, loc.code, width);
            await p.click(trigger);
            await p.waitFor(`!${openExpr}`, `${menuSel} close`);
          }
        } finally {
          await p.eval(closeAll);
        }
      },
    );
  });
});

check('9. With nomodule=1, empty, light and dark storage', async (ctx) => {
  const icons = {};
  const rows = [
    { label: 'empty storage', scheme: 'dark', mode: 'system', theme: 'dark' },
    { label: 'light storage', scheme: 'dark', storage: 'light', mode: 'light', theme: 'light' },
    { label: 'dark storage', scheme: 'light', storage: 'dark', mode: 'dark', theme: 'dark' },
  ].map((r) => ({ path: '/?nomodule=1', ...r }));
  await runPages(ctx, rows, async (p, r) => {
    const st = await p.state();
    const storage = r.storage ?? null;
    expect(st, {
      theme: r.theme,
      mode: r.mode,
      storage,
      summaryText: EN.modes[r.mode],
      ariaCurrent: false,
    });
    if (st.moduleScripts !== 0) throw new Error(`found ${st.moduleScripts} module scripts`);
    icons[r.mode] = st.icon;
  });
  const n = new Set(MODES.map((m) => icons[m])).size;
  if (n !== 3) throw new Error(`expected 3 distinct nomodule icons, saw ${n}`);
  for (const m of MODES) {
    if (ctx.knownIcons[m] && icons[m] !== ctx.knownIcons[m]) {
      throw new Error(`nomodule ${m} icon did not match full-page ${m} icon`);
    }
  }
});

check('10. Storage that throws SecurityError', async (ctx) => {
  const trap = () => {
    Object.defineProperty(window, 'localStorage', {
      configurable: true,
      get() {
        throw new DOMException('Storage disabled', 'SecurityError');
      },
    });
  };
  await ctx.open('/', { scheme: 'dark', initScript: trap }, async (p) => {
    const ok = await p.eval(() => {
      try {
        return void window.localStorage;
      } catch (e) {
        return e instanceof DOMException && e.name === 'SecurityError';
      }
    });
    if (!ok) throw new Error('localStorage getter trap did not throw SecurityError');
    expect(await p.state(false), { theme: 'dark', mode: 'system', summaryText: 'System' });
    await p.choose('light');
    const st = await p.state(false);
    expect(st, { theme: 'light', mode: 'light', summaryText: EN.modes.light, open: false });
    if (p.exceptions.length > 0) throw new Error(`uncaught: ${p.exceptions.join('; ')}`);
  });
});

check('11. JavaScript disabled', async (ctx) => {
  await ctx.open('/', { scheme: 'light', scriptsDisabled: true }, async (p) => {
    await p.send('DOM.enable');
    await p.send('CSS.enable');
    const { root } = await p.send('DOM.getDocument', { depth: 1 });
    const q = (selector) => p.send('DOM.querySelector', { nodeId: root.nodeId, selector });
    const { nodeId: htmlId } = await q('html');
    if (!htmlId) throw new Error('missing html element');
    const { attributes: a } = await p.send('DOM.getAttributes', { nodeId: htmlId });
    const attrs = new Map();
    for (let i = 0; i + 1 < a.length; i += 2) {
      attrs.set(a[i], a[i + 1]);
    }
    const errs = [];
    if (attrs.get('data-theme') !== 'dark') {
      errs.push(mismatch('data-theme', attrs.get('data-theme'), 'dark'));
    }
    if (attrs.has('data-theme-mode')) errs.push('data-theme-mode present in static HTML');
    const { nodeId: swId } = await q('.theme-switcher');
    if (!swId) {
      errs.push('missing .theme-switcher in static HTML');
    } else {
      const { computedStyle } = await p.send('CSS.getComputedStyleForNode', { nodeId: swId });
      const css = new Map(computedStyle.map((e) => [e.name, e.value]));
      const box = await p.send('DOM.getBoxModel', { nodeId: swId }).catch(() => null);
      const hasBox = (box?.model?.width ?? 0) > 0 && (box?.model?.height ?? 0) > 0;
      const d = css.get('display');
      const v = css.get('visibility');
      const o = Number.parseFloat(css.get('opacity') ?? '1');
      if (hasBox && d !== 'none' && v !== 'hidden' && v !== 'collapse' && o > 0) {
        errs.push(`.theme-switcher visible with JS disabled (${d}, ${v}, opacity=${o})`);
      }
    }
    if (errs.length > 0) throw new Error(errs.join('; '));
  });
});

check('12. No external network responses and no uncaught exceptions', (ctx) => {
  const top = (list) => list.slice(0, 5).join(', ');
  const errs = [];
  if (ctx.extRes.length) errs.push(`external responses (${ctx.extRes.length}): ${top(ctx.extRes)}`);
  if (ctx.uncaught.length) errs.push(`uncaught (${ctx.uncaught.length}): ${top(ctx.uncaught)}`);
  if (errs.length > 0) throw new Error(errs.join('; '));
});

if (!isDir(DIST_DIR)) {
  console.error(`dist/ directory not found at ${DIST_DIR}; run "bun run build" first.`);
  process.exit(1);
}
const chromeBin = findChrome();
if (!chromeBin) {
  const checked = ['CHROME_BIN', ...CHROME_CANDIDATES, CHROME_MAC].join(', ');
  console.error(`Chrome not found (checked ${checked}).`);
  process.exit(1);
}

let server = null;
let chrome = null;
let stopMonitor = null;
let cleanupPromise = null;
const cleanup = () => {
  cleanupPromise ??= (async () => {
    stopMonitor?.();
    await chrome?.close();
    await server?.close();
  })();
  return cleanupPromise;
};
const abort = (msg) => {
  console.error(msg);
  void cleanup().finally(() => process.exit(1));
};
const onTimeout = () => abort(`Theme check timed out after ${TIMEOUT.overall / 1000}s.`);
const overallTimer = setTimeout(onTimeout, TIMEOUT.overall);
const onSignal = (sig) => abort(`Theme check interrupted by ${sig}.`);
process.once('SIGINT', onSignal);
process.once('SIGTERM', onSignal);

let passed = 0;
let failed = 0;
try {
  server = await startServer(DIST_DIR);
  chrome = await startChrome(chromeBin);
  const ctx = {
    cdp: chrome.cdp,
    baseUrl: server.baseUrl,
    sessions: new Map(),
    extRes: [],
    uncaught: [],
    knownIcons: {},
  };
  ctx.open = (path, opts, fn) => openPage(ctx, path, opts, fn);
  let current = 'startup';
  stopMonitor = chrome.cdp.on((method, params, sid) => {
    if (method === 'Network.responseReceived') {
      const url = params.response?.url;
      if (!url) return;
      const host = URL.parse(url)?.hostname;
      if (host === undefined || (host && host !== '127.0.0.1')) {
        ctx.extRes.push(`[${current}] ${url}`);
      }
    } else if (method === 'Runtime.exceptionThrown') {
      const d = params.exceptionDetails;
      const msg = formatError(d?.exception?.description ?? d?.text ?? 'Unknown exception');
      ctx.uncaught.push(`[${current}] ${msg}`);
      ctx.sessions.get(sid)?.push(msg);
    }
  });
  for (const { name, run } of scenarios) {
    current = name;
    try {
      await run(ctx);
      passed += 1;
      console.log(`ok - ${name}`);
    } catch (err) {
      failed += 1;
      console.log(`not ok - ${name}: ${formatError(err)}`);
    }
  }
  console.log(`${passed} passed, ${failed} failed`);
  process.exitCode = failed > 0 ? 1 : 0;
} catch (err) {
  console.error(`Fatal error: ${formatError(err)}`);
  process.exitCode = 1;
} finally {
  clearTimeout(overallTimer);
  process.off('SIGINT', onSignal);
  process.off('SIGTERM', onSignal);
  await cleanup();
}
