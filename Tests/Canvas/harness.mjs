// Loads the real Canvas/canvas.js into a sandbox with a do-nothing DOM, so its
// pure logic (colors, letters, strokes, saved-state parsing, geometry) can be tested in Node.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';

const source = readFileSync(
  fileURLToPath(new URL('../../ColorBuddySwift/Canvas/canvas.js', import.meta.url)),
  'utf8'
);

// Any property, call or construction returns another stub; numbers read as 0, iteration is empty.
function stub(name = 'stub') {
  const target = function () {};
  return new Proxy(target, {
    get(_, key) {
      if (key === Symbol.toPrimitive) return hint => (hint === 'string' ? '' : 0);
      if (key === Symbol.iterator) return function* () {};
      if (key === 'then') return undefined; // not a promise
      if (key === 'length' || key === 'width' || key === 'height') return 0;
      if (key === 'dataset' || key === 'style') return {};
      return stub(`${name}.${String(key)}`);
    },
    set() { return true; },
    apply() { return stub(`${name}()`); },
    construct() { return stub(`new ${name}`); },
  });
}

// A 2D context whose fillStyle parses colors like a browser: valid hex or rgb() becomes
// lowercase #rrggbb, anything else leaves the previous value.
function fakeContext() {
  let fill = '#000000';
  const hex = n => Math.max(0, Math.min(255, n)).toString(16).padStart(2, '0');
  const context = stub('context2d');
  return new Proxy({}, {
    get(_, key) { return key === 'fillStyle' ? fill : context[key]; },
    set(_, key, value) {
      if (key !== 'fillStyle') { return true; }
      const text = String(value).trim().toLowerCase();
      let m;
      if ((m = text.match(/^#([0-9a-f])([0-9a-f])([0-9a-f])$/))) { fill = `#${m[1]}${m[1]}${m[2]}${m[2]}${m[3]}${m[3]}`; }
      else if (/^#[0-9a-f]{6}$/.test(text)) { fill = text; }
      else if ((m = text.match(/^rgb\((\d+),\s*(\d+),\s*(\d+)\)$/))) { fill = `#${hex(+m[1])}${hex(+m[2])}${hex(+m[3])}`; }
      else if (text === 'red') { fill = '#ff0000'; }
      return true;
    },
  });
}

function fakeDocument() {
  const base = stub('document');
  return new Proxy({}, {
    get(_, key) {
      if (key === 'createElement') {
        return tag => (tag === 'canvas' ? { getContext: () => fakeContext(), width: 0, height: 0 } : base.createElement(tag));
      }
      return base[key];
    },
  });
}

/// Runs canvas.js and returns the named top-level bindings (functions or consts).
export function loadCanvas(names, { name = null, messages = [] } = {}) {
  const context = {
    CANVAS_CONFIG: { name },
    console,
    Math, JSON, Number, String, Array, Object, Map, Set, WeakMap, Promise, Symbol, Error,
    Float32Array, Uint8Array, Uint8ClampedArray, Int32Array, Uint32Array, Path2D: class { constructor() {} },
    Intl,
    isFinite, isNaN, parseFloat, parseInt,
    performance: { now: () => 0 },
    setTimeout: () => 0, clearTimeout() {}, setInterval: () => 0, clearInterval() {},
    requestAnimationFrame: () => 0, cancelAnimationFrame() {},
    ResizeObserver: class { observe() {} },
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    devicePixelRatio: 2,
    document: fakeDocument(),
    navigator: { maxTouchPoints: 0 },
    webkit: { messageHandlers: { coloring: { postMessage: m => messages.push(m) } } },
  };
  context.window = context;
  context.globalThis = context;
  context.addEventListener = () => {};
  vm.createContext(context);
  const exports = `\n;({ ${names.join(', ')} })`;
  return vm.runInContext(source + exports, context, { filename: 'canvas.js' });
}
