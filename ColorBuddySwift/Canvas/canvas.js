// Mo the Painter coloring canvas. Loaded into a WKWebView by SVGColoringCanvas.swift,
// which defines CANVAS_CONFIG before this script and the page SVG inside #layers.
const WHITE = '#FFFFFF';
const MAX_CANVAS_PIXELS = 12000000;
const MAX_MAP_PIXELS = 1500000;
const MAX_MASKS = 8;
const TAP_SLOP_POINTS = 4;
const MIN_STEP_POINTS = 0.75;
const SNAP_POINTS = 14;
const MAX_ZOOM = 6;
const PAN_SLOP_POINTS = 10;
const PINCH_GRACE_MS = 300;
// Touch and hold still on a colored spot to pick up its color.
const HOLD_MS = 550;
const HOLD_SLOP_POINTS = 8;
// A quick two-finger tap undoes, a three-finger tap redoes, like other iPad drawing apps.
const FINGER_TAP_MS = 350;
const PAGE_MARGIN_POINTS = 20;
const RIPPLE_MS = 340;
const SVG_NS = 'http://www.w3.org/2000/svg';
const reducedMotion = window.matchMedia ? window.matchMedia('(prefers-reduced-motion: reduce)') : null;
const IDENTITY = { s: 1, x: 0, y: 0 };
const SHAPES = new Set(['path', 'circle', 'ellipse', 'rect', 'polygon', 'polyline', 'line', 'text', 'use', 'image']);

const stage = document.getElementById('stage');
const layers = document.getElementById('layers');
const hoverRing = document.getElementById('hover');
const svg = layers.querySelector('svg');
// The page's own art box; the unzoomed view adds a margin around it so zoomed art can reach the stage edges.
const pageBox = (svg.getAttribute('viewBox') || '').trim().split(/[\s,]+/).map(Number);
let baseViewBoxAttr = svg.getAttribute('viewBox');
let outline = null;
const paintCanvas = document.getElementById('paint');
const liveCanvas = document.getElementById('live');
const paint = paintCanvas.getContext('2d');
const live = liveCanvas.getContext('2d');
const colorScratch = document.createElement('canvas').getContext('2d');
const legacyHolder = document.createElementNS('http://www.w3.org/2000/svg', 'svg');

let selectedPaint = '#3D7AF5';
let selectedStamp = 'star';
// Brush styles besides the plain marker; a stroke keeps its style as b.
const BRUSHES = new Set(['crayon', 'neon', 'dotted', 'magic', 'spray', 'watercolor', 'highlighter', 'chalk', 'dashed', 'sparkle']);
let selectedBrush = 'marker';
let selectedTool = 'bucket';
let inputMode = 'draw';
const ignoredPointers = new Set();
let brushSize = 22;
// Fingers stop painting once a Pencil has been used here, so a resting hand never draws.
let pencilOnly = false;
let penSeen = false;
// Mirror mode copies brush strokes and stamps across the middle of the page.
// 'off', 'two' (copied left to right), 'four' (also top to bottom, like a kaleidoscope)
// or 'six' (turned around the middle six times, like a snowflake).
let mirrorMode = 'off';
let mirrorLine = null;
let mirrorLineAcross = null;

const regions = new Map();
const fills = new Map();
let strokes = [];
let undoStack = [];
let redoStack = [];
let active = null;

let ratio = 1;
let view = null;
let inverse = null;
let unitsPerPoint = 1;
let liveRect = null;
// What the last frame of the stroke in progress left on the live canvas; see renderLive.
let liveTail = null;
// While part of the page is being redrawn, the device-pixel box nothing needs to be drawn outside of.
let drawBounds = null;
let frameRequested = false;
let saveTimer = null;
let isDirty = false;
let lastHistory = '';
let stageLeft = 0;
let stageTop = 0;
let layoutSize = '';
let stageWidth = 0;
let stageHeight = 0;

// Zoom maps the unzoomed stage onto the screen: screen = base * s + (x, y), in stage points.
// zoom is what the layers render crisply; target is what the screen shows. The gap between them is a CSS transform.
let zoom = IDENTITY;
let target = IDENTITY;
let zoomToken = 0;
let zoomPending = false;
let zoomAnimationTimer = null;
let previewStale = false;
let pinch = null;
let tap = null;
// A Pencil can land before a pinch's sharper region map is ready. Keep that input
// in art coordinates so the first mark after zooming is not silently dropped.
let deferredInput = [];
const deferredPointers = new Set();
let flushAfterDeferredInput = false;

// Region map: which region owns each pixel, used to keep paint inside the lines.
const regionKeys = [''];
const masks = new Map();
let regionMap = null;
let baseMap = null;
let mapPending = false;
let mapToken = 0;
let regionMapReady = Promise.resolve();

// Script errors are otherwise invisible inside the app; debug builds print them.
window.addEventListener('error', event => post({ kind: 'log', message: `${event.message} @${event.lineno}:${event.colno}` }));
window.addEventListener('unhandledrejection', event => post({ kind: 'log', message: `Unhandled rejection: ${event.reason}` }));

function post(message) {
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.coloring) {
    window.webkit.messageHandlers.coloring.postMessage(message);
  }
}

// Any CSS color (hex, rgb(), names) to uppercase #RRGGBB.
function normalizeColor(value) {
  if (!value) { return WHITE; }
  colorScratch.fillStyle = '#000000';
  colorScratch.fillStyle = String(value);
  const color = colorScratch.fillStyle;
  return color[0] === '#' ? color.toUpperCase() : WHITE;
}

function round(value) {
  return Math.round(value * 10) / 10;
}

// MARK: Paints

// A paint is a plain '#RRGGBB', '<effect>:#RRGGBB' (the color with a white pattern on it), or 'rainbow'.
// Fills use the same paints as SVG patterns; brush strokes and stamps use matching canvas patterns,
// both anchored at the page origin so a fill and a stroke of the same paint line up.
const EFFECTS = new Set(['glitter', 'dots', 'stripes', 'checks', 'zigzag', 'diamonds', 'waves', 'stars', 'hearts', 'moons', 'flowers', 'confetti', 'fade']);
// Fade: the color at the top softening to a pale tint of itself at the bottom.
const FADE_LIGHTEN = 0.7;
const RAINBOW = ['#F03C3C', '#FF8A1F', '#FFD23F', '#3FBF66', '#3D7AF5', '#9B38F2'];
const TILE_PIXELS = 64;
const canvasPaints = new Map();
let paintDefs = null;

function normalizePaint(value) {
  const text = String(value || '');
  if (text === 'rainbow') { return text; }
  const colon = text.indexOf(':');
  if (colon > 0 && EFFECTS.has(text.slice(0, colon))) {
    return `${text.slice(0, colon)}:${normalizeColor(text.slice(colon + 1))}`;
  }
  return normalizeColor(text);
}

function paintParts(value) {
  if (value === 'rainbow') { return { effect: 'rainbow', color: RAINBOW[0] }; }
  const colon = value.indexOf(':');
  return colon > 0 ? { effect: value.slice(0, colon), color: value.slice(colon + 1) } : { effect: '', color: value };
}

// Mixes a #RRGGBB color toward white (amount > 0) or black (amount < 0).
function shade(hex, amount) {
  const value = parseInt(hex.slice(1), 16);
  const target = amount > 0 ? 255 : 0;
  const mix = channel => Math.round(channel + (target - channel) * Math.abs(amount));
  const r = mix((value >> 16) & 255);
  const g = mix((value >> 8) & 255);
  const b = mix(value & 255);
  return '#' + ((1 << 24) | (r << 16) | (g << 8) | b).toString(16).slice(1).toUpperCase();
}

function starPath(cx, cy, outer, inner, points) {
  let d = '';
  for (let i = 0; i < points * 2; i += 1) {
    const radius = i % 2 ? inner : outer;
    const angle = -Math.PI / 2 + i * Math.PI / points;
    d += `${i ? 'L' : 'M'}${(cx + radius * Math.cos(angle)).toFixed(4)} ${(cy + radius * Math.sin(angle)).toFixed(4)}`;
  }
  return d + 'Z';
}

// The stamp's heart outline (a unit circle around 0,0) moved to (cx, cy) and scaled by s.
function heartPath(cx, cy, s) {
  const p = (x, y) => `${(cx + x * s).toFixed(4)} ${(cy + y * s).toFixed(4)}`;
  return `M${p(0, 0.9)}C${p(-0.35, 0.62)} ${p(-1, 0.18)} ${p(-1, -0.3)}C${p(-1, -0.72)} ${p(-0.68, -0.95)} ${p(-0.38, -0.95)}`
    + `C${p(-0.18, -0.95)} ${p(-0.05, -0.84)} ${p(0, -0.7)}C${p(0.05, -0.84)} ${p(0.18, -0.95)} ${p(0.38, -0.95)}`
    + `C${p(0.68, -0.95)} ${p(1, -0.72)} ${p(1, -0.3)}C${p(1, 0.18)} ${p(0.35, 0.62)} ${p(0, 0.9)}Z`;
}

// The stamp's moon outline (a unit circle around 0,0) moved to (cx, cy) and scaled by s.
function moonPath(cx, cy, s) {
  const p = (x, y) => `${(cx + x * s).toFixed(4)} ${(cy + y * s).toFixed(4)}`;
  return `M${p(0.35, -0.92)}A${s} ${s} 0 1 0 ${p(0.92, 0.35)}A${(0.78 * s).toFixed(4)} ${(0.78 * s).toFixed(4)} 0 0 1 ${p(0.35, -0.92)}Z`;
}

// One repeat of a pattern as shapes in a unit square; scale is the tile size in tileUnits().
function tileFor(effect, color) {
  const base = { kind: 'rect', x: 0, y: 0, w: 1, h: 1, fill: color };
  if (effect === 'dots') {
    return { scale: 1, rotate: 0, shapes: [base,
      { kind: 'circle', x: 0.25, y: 0.25, r: 0.15, fill: '#FFFFFF', opacity: 0.9 },
      { kind: 'circle', x: 0.75, y: 0.75, r: 0.15, fill: '#FFFFFF', opacity: 0.9 }] };
  }
  if (effect === 'stripes') {
    return { scale: 1, rotate: 45, shapes: [base, { kind: 'rect', x: 0, y: 0, w: 0.35, h: 1, fill: '#FFFFFF', opacity: 0.85 }] };
  }
  if (effect === 'checks') {
    // A checkerboard: two pale squares in each tile, corner to corner.
    return { scale: 1.2, rotate: 0, shapes: [base,
      { kind: 'rect', x: 0, y: 0, w: 0.5, h: 0.5, fill: '#FFFFFF', opacity: 0.8 },
      { kind: 'rect', x: 0.5, y: 0.5, w: 0.5, h: 0.5, fill: '#FFFFFF', opacity: 0.8 }] };
  }
  if (effect === 'zigzag') {
    // A pale zigzag band across each tile; its ends meet the next tile's, so the rows run on.
    return { scale: 1.2, rotate: 0, shapes: [base,
      { kind: 'path', d: 'M0 0.5L0.25 0.22L0.5 0.5L0.75 0.22L1 0.5L1 0.78L0.75 0.5L0.5 0.78L0.25 0.5L0 0.78Z', fill: '#FFFFFF', opacity: 0.85 }] };
  }
  if (effect === 'diamonds') {
    // A pale diamond in each tile, like a harlequin print.
    return { scale: 1.2, rotate: 0, shapes: [base,
      { kind: 'path', d: 'M0.5 0.08L0.92 0.5L0.5 0.92L0.08 0.5Z', fill: '#FFFFFF', opacity: 0.85 }] };
  }
  if (effect === 'waves') {
    // A pale wavy band across each tile; its ends meet the next tile's, so the waves run on.
    return { scale: 1.2, rotate: 0, shapes: [base,
      { kind: 'path', d: 'M0 0.5C0.125 0.2 0.375 0.2 0.5 0.5C0.625 0.8 0.875 0.8 1 0.5L1 0.72C0.875 1.02 0.625 1.02 0.5 0.72C0.375 0.42 0.125 0.42 0 0.72Z', fill: '#FFFFFF', opacity: 0.85 }] };
  }
  if (effect === 'hearts') {
    return { scale: 1.3, rotate: 0, shapes: [base,
      { kind: 'path', d: heartPath(0.27, 0.28, 0.16), fill: '#FFFFFF', opacity: 0.92 },
      { kind: 'path', d: heartPath(0.75, 0.76, 0.16), fill: '#FFFFFF', opacity: 0.92 }] };
  }
  if (effect === 'confetti') {
    // Little bits of party paper in other colors, scattered the same way in every tile.
    return { scale: 1.6, rotate: 0, shapes: [base,
      { kind: 'circle', x: 0.22, y: 0.22, r: 0.06, fill: '#FF7EB6', opacity: 1 },
      { kind: 'rect', x: 0.52, y: 0.1, w: 0.14, h: 0.06, fill: '#FFD23F', opacity: 1 },
      { kind: 'circle', x: 0.84, y: 0.3, r: 0.05, fill: '#3D7AF5', opacity: 1 },
      { kind: 'rect', x: 0.1, y: 0.58, w: 0.06, h: 0.14, fill: '#3FBF66', opacity: 1 },
      { kind: 'circle', x: 0.46, y: 0.52, r: 0.05, fill: '#FFFFFF', opacity: 1 },
      { kind: 'rect', x: 0.68, y: 0.72, w: 0.14, h: 0.06, fill: '#FF7EB6', opacity: 1 },
      { kind: 'circle', x: 0.3, y: 0.86, r: 0.05, fill: '#FFD23F', opacity: 1 }] };
  }
  if (effect === 'flowers') {
    return { scale: 1.4, rotate: 0, shapes: [base,
      { kind: 'path', d: flowerPath(0.5, 0.5, 0.3), fill: '#FFFFFF', opacity: 0.92 },
      { kind: 'circle', x: 0.5, y: 0.5, r: 0.05, fill: color, opacity: 1 }] };
  }
  if (effect === 'moons') {
    return { scale: 1.3, rotate: 0, shapes: [base,
      { kind: 'path', d: moonPath(0.5, 0.5, 0.34), fill: '#FFFFFF', opacity: 0.92 }] };
  }
  if (effect === 'stars') {
    return { scale: 1.4, rotate: 0, shapes: [base, { kind: 'path', d: starPath(0.5, 0.5, 0.32, 0.14, 5), fill: '#FFFFFF', opacity: 0.95 }] };
  }
  // Glitter: specks of white, lighter and darker shades, plus two little sparkles, the same in every tile.
  const shapes = [base];
  const light = shade(color, 0.6);
  const dark = shade(color, -0.3);
  let seed = 7;
  const random = () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
  for (let i = 0; i < 18; i += 1) {
    const pick = random();
    shapes.push({
      kind: 'circle',
      x: 0.05 + random() * 0.9,
      y: 0.05 + random() * 0.9,
      r: 0.012 + random() * 0.025,
      fill: pick < 0.45 ? '#FFFFFF' : (pick < 0.75 ? light : dark),
      opacity: 0.95
    });
  }
  shapes.push({ kind: 'path', d: starPath(0.3, 0.68, 0.09, 0.02, 4), fill: '#FFFFFF', opacity: 1 });
  shapes.push({ kind: 'path', d: starPath(0.78, 0.22, 0.07, 0.016, 4), fill: '#FFFFFF', opacity: 1 });
  return { scale: 2, rotate: 0, shapes };
}

// Pattern size in art units, relative to the page so every page gets the same number of dots across.
function tileUnits() {
  const span = pageBox.length === 4 && pageBox[2] > 0 && pageBox[3] > 0 ? Math.max(pageBox[2], pageBox[3]) : 400;
  return span / 34;
}

// The CSS fill for a region: a plain color, or a pattern or gradient added to the page once per paint.
function fillValue(value) {
  const { effect, color } = paintParts(value);
  if (!effect) { return color; }
  const id = `paint-${effect}-${color.slice(1)}`;
  if (!document.getElementById(id)) {
    if (!paintDefs) {
      paintDefs = document.createElementNS(SVG_NS, 'defs');
      svg.insertBefore(paintDefs, svg.firstChild);
    }
    const def = effect === 'rainbow' ? rainbowGradient(id)
      : effect === 'fade' ? fadeGradient(id, color)
      : svgPattern(id, tileFor(effect, color));
    paintDefs.appendChild(def);
  }
  return `url(#${id})`;
}

// Spans each region's own box, so every region gets the whole rainbow.
function rainbowGradient(id) {
  const gradient = document.createElementNS(SVG_NS, 'linearGradient');
  gradient.id = id;
  ['x1', 'y1'].forEach(name => gradient.setAttribute(name, '0'));
  ['x2', 'y2'].forEach(name => gradient.setAttribute(name, '1'));
  RAINBOW.forEach((color, index) => {
    const stop = document.createElementNS(SVG_NS, 'stop');
    stop.setAttribute('offset', index / (RAINBOW.length - 1));
    stop.setAttribute('stop-color', color);
    gradient.appendChild(stop);
  });
  return gradient;
}

// Spans each region's own box top to bottom, like the rainbow.
function fadeGradient(id, color) {
  const gradient = document.createElementNS(SVG_NS, 'linearGradient');
  gradient.id = id;
  gradient.setAttribute('x1', '0');
  gradient.setAttribute('y1', '0');
  gradient.setAttribute('x2', '0');
  gradient.setAttribute('y2', '1');
  [[0, color], [1, shade(color, FADE_LIGHTEN)]].forEach(([offset, stopColor]) => {
    const stop = document.createElementNS(SVG_NS, 'stop');
    stop.setAttribute('offset', offset);
    stop.setAttribute('stop-color', stopColor);
    gradient.appendChild(stop);
  });
  return gradient;
}

function svgPattern(id, tile) {
  const size = tileUnits() * tile.scale;
  const pattern = document.createElementNS(SVG_NS, 'pattern');
  pattern.id = id;
  pattern.setAttribute('patternUnits', 'userSpaceOnUse');
  pattern.setAttribute('width', size);
  pattern.setAttribute('height', size);
  if (tile.rotate) { pattern.setAttribute('patternTransform', `rotate(${tile.rotate})`); }
  tile.shapes.forEach(shape => {
    let element;
    if (shape.kind === 'rect') {
      element = document.createElementNS(SVG_NS, 'rect');
      element.setAttribute('x', shape.x * size);
      element.setAttribute('y', shape.y * size);
      element.setAttribute('width', shape.w * size);
      element.setAttribute('height', shape.h * size);
    } else if (shape.kind === 'circle') {
      element = document.createElementNS(SVG_NS, 'circle');
      element.setAttribute('cx', shape.x * size);
      element.setAttribute('cy', shape.y * size);
      element.setAttribute('r', shape.r * size);
    } else {
      element = document.createElementNS(SVG_NS, 'path');
      element.setAttribute('d', shape.d);
      element.setAttribute('transform', `scale(${size})`);
    }
    element.setAttribute('fill', shape.fill);
    if (shape.opacity !== undefined) { element.setAttribute('fill-opacity', shape.opacity); }
    pattern.appendChild(element);
  });
  return pattern;
}

// The canvas fill/stroke style for a paint. Canvas patterns and gradients work on any context.
function canvasPaint(value) {
  const { effect, color } = paintParts(value);
  if (!effect) { return color; }
  const cached = canvasPaints.get(value);
  if (cached) { return cached; }

  let style;
  if (effect === 'rainbow') {
    // Strokes have no region box, so the rainbow runs across the whole page.
    const [x, y, w, h] = pageBox.length === 4 && pageBox[2] > 0 ? pageBox : [0, 0, 400, 400];
    style = paint.createLinearGradient(x, y, x + w, y + h);
    RAINBOW.forEach((stop, index) => style.addColorStop(index / (RAINBOW.length - 1), stop));
  } else if (effect === 'fade') {
    // Strokes fade from the top of the page to the bottom.
    const [, y, , h] = pageBox.length === 4 && pageBox[3] > 0 ? pageBox : [0, 0, 400, 400];
    style = paint.createLinearGradient(0, y, 0, y + h);
    style.addColorStop(0, color);
    style.addColorStop(1, shade(color, FADE_LIGHTEN));
  } else {
    const tile = tileFor(effect, color);
    const pixels = Math.round(TILE_PIXELS * tile.scale);
    const canvas = document.createElement('canvas');
    canvas.width = pixels;
    canvas.height = pixels;
    const context = canvas.getContext('2d');
    context.scale(pixels, pixels);
    tile.shapes.forEach(shape => {
      context.globalAlpha = shape.opacity === undefined ? 1 : shape.opacity;
      context.fillStyle = shape.fill;
      if (shape.kind === 'rect') {
        context.fillRect(shape.x, shape.y, shape.w, shape.h);
      } else if (shape.kind === 'circle') {
        context.beginPath();
        context.arc(shape.x, shape.y, shape.r, 0, Math.PI * 2);
        context.fill();
      } else {
        context.fill(new Path2D(shape.d));
      }
    });
    style = paint.createPattern(canvas, 'repeat');
    style.setTransform(new DOMMatrix().rotate(tile.rotate).scale(tileUnits() * tile.scale / pixels));
  }
  canvasPaints.set(value, style);
  return style;
}

// MARK: Stamps

// Outlines around a unit circle, drawn at STAMP_SCALE times the brush size.
const STAMP_SCALE = 1.2;
// Include outlines and tilted trail corners, not just the stamp's nominal radius.
// Shared by hover previews and clear/copy bounds so none of them clip the same stamp.
const STAMP_REACH = 1.4;

// The stamp's flower around 0,0 with radius 1; patterns pass a center and scale.
function flowerPath(cx = 0, cy = 0, scale = 1) {
  const point = (angle, radius) => `${(cx + scale * radius * Math.cos(angle)).toFixed(4)} ${(cy + scale * radius * Math.sin(angle)).toFixed(4)}`;
  const step = Math.PI * 2 / 5;
  let d = `M${point(-Math.PI / 2 - step / 2, 0.38)}`;
  for (let i = 0; i < 5; i += 1) {
    const angle = -Math.PI / 2 + i * step;
    d += `C${point(angle - step * 0.55, 1.15)} ${point(angle + step * 0.55, 1.15)} ${point(angle + step / 2, 0.38)}`;
  }
  return d + 'Z';
}

// A round sun with eight wide rays, each its own outline.
function sunPath() {
  let d = 'M0.5 0A0.5 0.5 0 1 1 -0.5 0A0.5 0.5 0 1 1 0.5 0Z';
  for (let i = 0; i < 8; i += 1) {
    const a = i * Math.PI / 4;
    const p = (r, t) => `${(r * Math.cos(a + t)).toFixed(4)} ${(r * Math.sin(a + t)).toFixed(4)}`;
    d += `M${p(0.6, -0.3)}L${p(1, 0)}L${p(0.6, 0.3)}Z`;
  }
  return d;
}

const STAMP_PATHS = new Map([
  ['star', new Path2D(starPath(0, 0, 1, 0.45, 5))],
  ['heart', new Path2D('M0 0.9C-0.35 0.62 -1 0.18 -1 -0.3C-1 -0.72 -0.68 -0.95 -0.38 -0.95C-0.18 -0.95 -0.05 -0.84 0 -0.7C0.05 -0.84 0.18 -0.95 0.38 -0.95C0.68 -0.95 1 -0.72 1 -0.3C1 0.18 0.35 0.62 0 0.9Z')],
  ['flower', new Path2D(flowerPath())],
  ['sparkle', new Path2D(starPath(0, 0, 1, 0.28, 4))],
  ['moon', new Path2D('M0.35 -0.92A1 1 0 1 0 0.92 0.35A0.78 0.78 0 0 1 0.35 -0.92Z')],
  ['cloud', new Path2D('M-0.72 0.5A0.3 0.3 0 0 1 -0.66 -0.08A0.46 0.46 0 0 1 0.2 -0.48A0.4 0.4 0 0 1 0.84 0.02A0.26 0.26 0 0 1 0.72 0.5Z')],
  ['bolt', new Path2D('M0.25 -1L-0.6 0.12L-0.05 0.12L-0.3 1L0.62 -0.22L0.06 -0.22Z')],
  // A pad and four toes, each its own outline.
  ['paw', new Path2D('M-0.5 0.38a0.5 0.42 0 1 0 1 0a0.5 0.42 0 1 0 -1 0ZM-0.82 -0.2a0.2 0.2 0 1 0 0.4 0a0.2 0.2 0 1 0 -0.4 0ZM-0.46 -0.62a0.22 0.22 0 1 0 0.44 0a0.22 0.22 0 1 0 -0.44 0ZM0.02 -0.62a0.22 0.22 0 1 0 0.44 0a0.22 0.22 0 1 0 -0.44 0ZM0.42 -0.2a0.2 0.2 0 1 0 0.4 0a0.2 0.2 0 1 0 -0.4 0Z')],
  // A pointed leaf; the open line is its stem and middle vein, drawn by the outline.
  ['leaf', new Path2D('M-0.62 0.62C-0.9 -0.2 -0.3 -0.9 0.9 -0.9C0.9 0.3 0.2 0.9 -0.62 0.62ZM-0.95 0.95L0.42 -0.42')],
  // A round body with a head, four spots and a middle line (open).
  ['ladybug', new Path2D('M-0.78 0.15a0.78 0.82 0 1 0 1.56 0a0.78 0.82 0 1 0 -1.56 0ZM-0.42 -0.62A0.42 0.34 0 0 1 0.42 -0.62ZM-0.56 -0.05a0.16 0.16 0 1 0 0.32 0a0.16 0.16 0 1 0 -0.32 0ZM0.24 -0.05a0.16 0.16 0 1 0 0.32 0a0.16 0.16 0 1 0 -0.32 0ZM-0.51 0.42a0.16 0.16 0 1 0 0.32 0a0.16 0.16 0 1 0 -0.32 0ZM0.19 0.42a0.16 0.16 0 1 0 0.32 0a0.16 0.16 0 1 0 -0.32 0ZM0 -0.65L0 0.97')],
  // An oval balloon, its knot, and a curly string (open).
  ['balloon', new Path2D('M-0.62 -0.28a0.62 0.7 0 1 0 1.24 0a0.62 0.7 0 1 0 -1.24 0ZM0 0.42L-0.12 0.56L0.12 0.56ZM0 0.56C0.2 0.68 -0.2 0.84 0 0.98')],
  // A scalloped canopy; the open line is the handle.
  ['umbrella', new Path2D('M-0.95 0.05A0.95 1 0 0 1 0.95 0.05A0.32 0.2 0 0 1 0.32 0.05A0.32 0.2 0 0 1 -0.32 0.05A0.32 0.2 0 0 1 -0.95 0.05ZM0 0.05L0 0.75A0.18 0.18 0 0 1 -0.36 0.75')],
  // A roof, walls, a door and a window.
  ['house', new Path2D('M-0.95 -0.1L0 -0.9L0.95 -0.1ZM-0.7 -0.1L-0.7 0.85L0.7 0.85L0.7 -0.1ZM-0.18 0.85L-0.18 0.35L0.18 0.35L0.18 0.85ZM0.3 0.1L0.55 0.1L0.55 0.35L0.3 0.35Z')],
  // A round crown of leaves on a trunk.
  ['tree', new Path2D('M0 -0.95C0.5 -0.95 0.85 -0.6 0.85 -0.15C0.85 0.3 0.5 0.5 0.2 0.5L-0.2 0.5C-0.5 0.5 -0.85 0.3 -0.85 -0.15C-0.85 -0.6 -0.5 -0.95 0 -0.95ZM-0.15 0.5L0.15 0.5L0.15 0.95L-0.15 0.95Z')],
  // A round head with two ears, a snout, a nose and two eyes.
  ['teddy', new Path2D('M-0.7 0.05a0.7 0.7 0 1 0 1.4 0a0.7 0.7 0 1 0 -1.4 0ZM-0.85 -0.6a0.3 0.3 0 1 0 0.6 0a0.3 0.3 0 1 0 -0.6 0ZM0.25 -0.6a0.3 0.3 0 1 0 0.6 0a0.3 0.3 0 1 0 -0.6 0ZM-0.32 0.3a0.32 0.25 0 1 0 0.64 0a0.32 0.25 0 1 0 -0.64 0ZM-0.1 0.18L0.1 0.18L0 0.3ZM-0.35 -0.12a0.07 0.07 0 1 0 0.14 0a0.07 0.07 0 1 0 -0.14 0ZM0.21 -0.12a0.07 0.07 0 1 0 0.14 0a0.07 0.07 0 1 0 -0.14 0Z')],
  // A box and its lid, a ribbon down the middle and a bow of two loops.
  ['gift', new Path2D('M-0.8 -0.2L0.8 -0.2L0.8 0.9L-0.8 0.9ZM-0.9 -0.55L0.9 -0.55L0.9 -0.2L-0.9 -0.2ZM-0.12 -0.55L0.12 -0.55L0.12 0.9L-0.12 0.9ZM0 -0.55C-0.3 -0.95 -0.75 -0.85 -0.55 -0.55ZM0 -0.55C0.3 -0.95 0.75 -0.85 0.55 -0.55Z')],
  // A folded paper plane; the open line is its fold.
  ['paperPlane', new Path2D('M-1 -0.1L1 -0.9L0.35 0.9L-0.1 0.25ZM-0.1 0.25L1 -0.9')],
  // A raindrop; the open line is its shine.
  ['drop', new Path2D('M0 -1C0.15 -0.6 0.75 -0.1 0.75 0.4C0.75 0.8 0.42 1 0 1C-0.42 1 -0.75 0.8 -0.75 0.4C-0.75 -0.1 -0.15 -0.6 0 -1ZM-0.4 0.35C-0.4 0.55 -0.3 0.7 -0.15 0.78')],
  // A bell with a knob on top and a clapper below.
  ['bell', new Path2D('M-0.75 0.5C-0.75 0.4 -0.55 0.3 -0.55 -0.1C-0.55 -0.55 -0.3 -0.8 0 -0.8C0.3 -0.8 0.55 -0.55 0.55 -0.1C0.55 0.3 0.75 0.4 0.75 0.5ZM-0.1 -0.9a0.1 0.1 0 1 0 0.2 0a0.1 0.1 0 1 0 -0.2 0ZM-0.22 0.72a0.22 0.22 0 1 0 0.44 0a0.22 0.22 0 1 0 -0.44 0Z')],
  // A cake on a plate with a candle and flame; the open line is the icing.
  ['cake', new Path2D('M-0.9 0.55L0.9 0.55L0.9 0.95L-0.9 0.95ZM-0.7 -0.1L0.7 -0.1L0.7 0.55L-0.7 0.55ZM-0.07 -0.6L0.07 -0.6L0.07 -0.1L-0.07 -0.1ZM0 -1C0.12 -0.85 0.12 -0.75 0 -0.65C-0.12 -0.75 -0.12 -0.85 0 -1ZM-0.7 0.15C-0.5 0.3 -0.35 0.3 -0.2 0.15C-0.05 0 0.1 0 0.25 0.15C0.4 0.3 0.55 0.3 0.7 0.15')],
  // Two sails and a hull; the open line is the mast.
  ['sailboat', new Path2D('M-0.05 -0.9L-0.05 0.35L-0.75 0.35ZM0.1 -0.5L0.1 0.35L0.7 0.35ZM-0.9 0.5L0.9 0.5L0.6 0.95L-0.6 0.95ZM0.025 -0.9L0.025 0.5')],
  // An airplane seen from above: a body and two wings.
  ['airplane', new Path2D('M0 -1C0.12 -1 0.15 -0.7 0.15 -0.4L0.15 0.7L0.35 0.9L0.35 1L0 0.9L-0.35 1L-0.35 0.9L-0.15 0.7L-0.15 -0.4C-0.15 -0.7 -0.12 -1 0 -1ZM-0.15 -0.2L-1 0.35L-1 0.5L-0.15 0.2ZM0.15 -0.2L1 0.35L1 0.5L0.15 0.2Z')],
  // A car with two windows and two wheels.
  ['car', new Path2D('M-0.95 0.5L-0.95 0.1L-0.7 -0.05L-0.4 -0.05L-0.2 -0.5L0.4 -0.5L0.65 -0.05L0.9 0.05L0.95 0.5ZM-0.12 -0.4L-0.3 -0.05L0.1 -0.05L0.1 -0.4ZM0.2 -0.4L0.2 -0.05L0.55 -0.05L0.35 -0.4ZM-0.72 0.5a0.22 0.22 0 1 0 0.44 0a0.22 0.22 0 1 0 -0.44 0ZM0.28 0.5a0.22 0.22 0 1 0 0.44 0a0.22 0.22 0 1 0 -0.44 0Z')],
  // A light bulb: the glass, a neck and two screw rings.
  ['lightbulb', new Path2D('M-0.3 0.1C-0.6 -0.1 -0.6 -0.9 0 -0.9C0.6 -0.9 0.6 -0.1 0.3 0.1L0.3 0.35H-0.3ZM-0.3 0.45H0.3V0.6H-0.3ZM-0.2 0.7H0.2V0.85H-0.2Z')],
  // A key: a ring with a hole, a shaft and two teeth.
  ['key', new Path2D('M-0.05 0A0.4 0.4 0 1 0 -0.85 0A0.4 0.4 0 1 0 -0.05 0ZM-0.31 0A0.14 0.14 0 1 0 -0.59 0A0.14 0.14 0 1 0 -0.31 0ZM-0.05 -0.1H0.95V0.1H-0.05ZM0.65 0.1V0.4H0.8V0.1ZM0.85 0.1V0.3H0.95V0.1Z')],
  // A cup on a saucer; the open line is the handle.
  ['cup', new Path2D('M-0.7 -0.3H0.5V0.3C0.5 0.65 0.25 0.75 -0.1 0.75C-0.45 0.75 -0.7 0.65 -0.7 0.3ZM-0.95 0.85a0.85 0.12 0 1 0 1.7 0a0.85 0.12 0 1 0 -1.7 0ZM0.5 -0.1C0.95 -0.1 0.95 0.45 0.5 0.4')],
  // A rainbow: three half rings and a half disc, nested, each its own outline.
  ['rainbow', new Path2D('M-1 0.55A1 1 0 0 1 1 0.55H0.72A0.72 0.72 0 0 0 -0.72 0.55ZM-0.64 0.55A0.64 0.64 0 0 1 0.64 0.55H0.36A0.36 0.36 0 0 0 -0.36 0.55ZM-0.28 0.55A0.28 0.28 0 0 1 0.28 0.55Z')],
  // A rain cloud with three raindrops, drawn as lines.
  ['rainCloud', new Path2D('M-0.72 0.15A0.3 0.3 0 0 1 -0.66 -0.43A0.46 0.46 0 0 1 0.2 -0.83A0.4 0.4 0 0 1 0.84 -0.33A0.26 0.26 0 0 1 0.72 0.15ZM-0.4 0.4L-0.5 0.75M0 0.4L-0.1 0.75M0.4 0.4L0.3 0.75')],
  // A cat's face: a round head, two pointed ears, two eyes and a nose; the open lines are whiskers.
  ['cat', new Path2D('M0.7 0.15A0.7 0.7 0 1 1 -0.7 0.15A0.7 0.7 0 1 1 0.7 0.15ZM-0.62 -0.3L-0.7 -0.95L-0.15 -0.58ZM0.62 -0.3L0.7 -0.95L0.15 -0.58ZM-0.19 0.05A0.09 0.09 0 1 0 -0.37 0.05A0.09 0.09 0 1 0 -0.19 0.05ZM0.37 0.05A0.09 0.09 0 1 0 0.19 0.05A0.09 0.09 0 1 0 0.37 0.05ZM-0.08 0.3L0.08 0.3L0 0.42ZM-0.45 0.35L-0.95 0.3M-0.45 0.45L-0.95 0.5M0.45 0.35L0.95 0.3M0.45 0.45L0.95 0.5')],
  // A puppy's face: a round head, two floppy ears, two eyes, a snout and a nose.
  ['dog', new Path2D('M0.6 0.1A0.6 0.6 0 1 1 -0.6 0.1A0.6 0.6 0 1 1 0.6 0.1ZM-0.5 -0.35C-1 -0.45 -1.05 0.55 -0.62 0.5ZM0.5 -0.35C1 -0.45 1.05 0.55 0.62 0.5ZM-0.14 0A0.08 0.08 0 1 0 -0.3 0A0.08 0.08 0 1 0 -0.14 0ZM0.3 0A0.08 0.08 0 1 0 0.14 0A0.08 0.08 0 1 0 0.3 0ZM0.25 0.3A0.25 0.2 0 1 1 -0.25 0.3A0.25 0.2 0 1 1 0.25 0.3ZM0.09 0.22A0.09 0.09 0 1 0 -0.09 0.22A0.09 0.09 0 1 0 0.09 0.22Z')],
  // The stamps below are unlocked in the sticker book.
  // An eighth note: an oval head, a stem up its right side and a flag.
  ['note', new Path2D('M-0.68 0.58a0.38 0.3 0 1 0 0.76 0a0.38 0.3 0 1 0 -0.76 0ZM-0.04 0.5L-0.04 -0.95L0.12 -0.95C0.2 -0.62 0.78 -0.48 0.6 0.08C0.5 -0.28 0.3 -0.42 0.12 -0.46L0.12 0.5Z')],
  // An oval body with a tail; the open line marks the gill.
  ['fish', new Path2D('M-0.78 0a0.62 0.46 0 1 0 1.24 0a0.62 0.46 0 1 0 -1.24 0ZM0.4 0L0.96 -0.46L0.96 0.46ZM-0.42 -0.3C-0.3 -0.1 -0.3 0.1 -0.42 0.3')],
  // A cut gem; the open line is the edge of its top face.
  ['gem', new Path2D('M-0.95 -0.3L-0.5 -0.82L0.5 -0.82L0.95 -0.3L0 0.95ZM-0.95 -0.3L0.95 -0.3')],
  ['crown', new Path2D('M-0.95 0.7L-0.95 -0.55L-0.48 -0.02L0 -0.8L0.48 -0.02L0.95 -0.55L0.95 0.7Z')],
  ['sun', new Path2D(sunPath())],
  ['snowflake', new Path2D(starPath(0, 0, 1, 0.36, 6))],
  // A flame with a smaller flame inside, each its own outline.
  ['flame', new Path2D('M0 -1C0.15 -0.55 0.8 -0.25 0.8 0.35C0.8 0.75 0.45 1 0 1C-0.45 1 -0.8 0.75 -0.8 0.3C-0.8 -0.05 -0.6 -0.3 -0.4 -0.45C-0.38 -0.2 -0.25 -0.05 -0.12 0C-0.2 -0.4 -0.1 -0.75 0 -1ZM0 0.25C0.2 0.45 0.3 0.6 0.3 0.7C0.3 0.85 0.15 0.95 0 0.95C-0.15 0.95 -0.3 0.85 -0.3 0.7C-0.3 0.55 -0.15 0.45 0 0.25Z')],
  // A cup, a stem and a base; the open lines are the handles.
  ['trophy', new Path2D('M-0.55 -0.9L0.55 -0.9L0.5 -0.1C0.45 0.25 0.2 0.35 0 0.35C-0.2 0.35 -0.45 0.25 -0.5 -0.1ZM-0.1 0.35L0.1 0.35L0.1 0.65L-0.1 0.65ZM-0.4 0.65L0.4 0.65L0.4 0.95L-0.4 0.95ZM-0.55 -0.7C-1 -0.7 -1 -0.1 -0.5 -0.05M0.55 -0.7C1 -0.7 1 -0.1 0.5 -0.05')],
  // A bird: body, head, beak and tail; the open line is its wing.
  ['bird', new Path2D('M-0.75 0.2a0.65 0.45 0 1 0 1.3 0a0.65 0.45 0 1 0 -1.3 0ZM0.13 -0.3a0.32 0.32 0 1 0 0.64 0a0.32 0.32 0 1 0 -0.64 0ZM0.75 -0.38L1 -0.25L0.75 -0.18ZM-0.7 0.1L-1 -0.15L-0.95 0.35ZM0.5 -0.36a0.05 0.05 0 1 0 0.1 0a0.05 0.05 0 1 0 -0.1 0ZM-0.45 0.15C-0.2 0.45 0.2 0.45 0.35 0.1')],
  // A game controller: the body, a plus pad and two buttons.
  ['gamepad', new Path2D('M-0.9 -0.3C-0.9 -0.6 -0.7 -0.65 -0.5 -0.65H0.5C0.7 -0.65 0.9 -0.6 0.9 -0.3L1 0.4C1 0.75 0.6 0.85 0.4 0.6L0.25 0.35H-0.25L-0.4 0.6C-0.6 0.85 -1 0.75 -1 0.4ZM-0.58 -0.32H-0.46V-0.22H-0.36V-0.1H-0.46V0H-0.58V-0.1H-0.68V-0.22H-0.58ZM0.36 -0.35a0.09 0.09 0 1 0 0.18 0a0.09 0.09 0 1 0 -0.18 0ZM0.54 -0.17a0.09 0.09 0 1 0 0.18 0a0.09 0.09 0 1 0 -0.18 0Z')],
  // A jigsaw piece with a knob on the top and right and a notch on the left.
  ['puzzle', new Path2D('M-0.7 -0.7H-0.2A0.2 0.2 0 1 1 0.2 -0.7H0.7V-0.2A0.2 0.2 0 1 1 0.7 0.2V0.7H-0.7V0.2A0.2 0.2 0 1 0 -0.7 -0.2Z')],
  // A magic wand: a slanted stick with a star at its tip.
  ['wand', new Path2D('M-0.793 0.907L-0.907 0.793L0.143 -0.257L0.257 -0.143Z' + starPath(0.45, -0.45, 0.45, 0.2, 5))],
  // A magnifying glass: a ring with a clear middle and a slanted handle.
  ['magnifier', new Path2D('M0.4 -0.2A0.6 0.6 0 1 1 -0.8 -0.2A0.6 0.6 0 1 1 0.4 -0.2ZM0.15 -0.2A0.35 0.35 0 1 0 -0.55 -0.2A0.35 0.35 0 1 0 0.15 -0.2ZM0.307 0.193L0.193 0.307L0.843 0.957L0.957 0.843Z')],
  // A painter's palette with four dabs of paint (the dabs are holes in it).
  ['palette', new Path2D('M0 -0.9C0.7 -0.9 1 -0.4 1 0.05C1 0.5 0.7 0.5 0.55 0.35C0.35 0.2 0.1 0.35 0.2 0.6C0.3 0.9 0 0.95 -0.3 0.9C-0.8 0.8 -1 0.3 -1 -0.1C-1 -0.6 -0.6 -0.9 0 -0.9ZM-0.36 -0.3A0.14 0.14 0 1 0 -0.64 -0.3A0.14 0.14 0 1 0 -0.36 -0.3ZM0.14 -0.55A0.14 0.14 0 1 0 -0.14 -0.55A0.14 0.14 0 1 0 0.14 -0.55ZM0.64 -0.25A0.14 0.14 0 1 0 0.36 -0.25A0.14 0.14 0 1 0 0.64 -0.25ZM-0.48 0.2A0.14 0.14 0 1 0 -0.76 0.2A0.14 0.14 0 1 0 -0.48 0.2Z')],
  // A hexagon with a smaller one inside it, each its own outline.
  ['hexagon', new Path2D('M0 -1L0.866 -0.5L0.866 0.5L0 1L-0.866 0.5L-0.866 -0.5ZM0 -0.5L0.433 -0.25L0.433 0.25L0 0.5L-0.433 0.25L-0.433 -0.25Z')],
  // A scalloped award seal: a wavy round edge with a round middle.
  ['seal', new Path2D(starPath(0, 0, 1, 0.82, 12) + 'M0.45 0A0.45 0.45 0 1 1 -0.45 0A0.45 0.45 0 1 1 0.45 0Z')],
  // A medal: two ribbons, a round disc and a star on it.
  ['medal', new Path2D('M-0.5 -0.95L-0.1 -0.95L-0.02 -0.27L-0.4 -0.27ZM0.5 -0.95L0.1 -0.95L0.02 -0.27L0.4 -0.27ZM0.55 0.35A0.55 0.55 0 1 1 -0.55 0.35A0.55 0.55 0 1 1 0.55 0.35Z' + starPath(0, 0.35, 0.3, 0.13, 5))],
  // An envelope with a heart on it; the open line is the flap.
  ['envelope', new Path2D('M-0.95 -0.6H0.95V0.6H-0.95ZM-0.95 -0.6L0 0.05L0.95 -0.6' + heartPath(0, 0.28, 0.2))],
  // Drawn as text (see drawLetters); the circle only stands in where a shape is needed.
  ['letters', new Path2D('M1 0A1 1 0 1 1 -1 0A1 1 0 1 1 1 0Z')],
  ['numbers', new Path2D('M1 0A1 1 0 1 1 -1 0A1 1 0 1 1 1 0Z')]
]);

// A sticker look: the paint inside a dark outline. Stamps aren't clipped to a region.
// A stamp stroke has one point for a tap, or a point per stamp for a trail dragged across the page.
// MARK: Letter stamps

// The ABC stamp places one letter per stamp, in order: the artist's name when one is set,
// otherwise the alphabet. Each stamp keeps the letters it placed (t), so saves and replays match.
const ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const letterSegmenter = typeof Intl.Segmenter === 'function' ? new Intl.Segmenter(undefined, { granularity: 'grapheme' }) : null;
let letterText = ALPHABET;
let letterIndex = 0;

function lettersIn(text) {
  return letterSegmenter ? Array.from(letterSegmenter.segment(text), item => item.segment) : Array.from(text);
}

function setLetters(text) {
  const letters = lettersIn(String(text || '').normalize('NFC')).filter(ch => ch.trim()).join('');
  const next = letters || ALPHABET;
  if (next === letterText) { return; }
  letterText = next;
  letterIndex = 0;
}

// The next n letters, without using them up (for a stamp still being placed).
function peekLetters(count) {
  const letters = lettersIn(letterText);
  return Array.from({ length: count }, (_, i) => letters[(letterIndex + i) % letters.length]).join('');
}

function stepLetters(count) {
  const length = lettersIn(letterText).length;
  letterIndex = ((letterIndex + count) % length + length) % length;
}

// The 123 stamp counts 1 to 10 and starts over; each stamp keeps its numbers (n).
let countIndex = 0;

function peekNumbers(count) {
  return Array.from({ length: count }, (_, i) => ((countIndex + i) % 10) + 1);
}

function stepNumbers(count) {
  countIndex = ((countIndex + count) % 10 + 10) % 10;
}

function stampPosition() {
  return { text: letterText, letter: letterIndex, number: countIndex };
}

function restoreStampPosition(saved) {
  const position = saved && typeof saved === 'object' ? saved : {};
  const length = lettersIn(letterText).length;
  letterIndex = position.text === letterText && Number.isFinite(position.letter)
    ? ((Math.trunc(position.letter) % length) + length) % length : 0;
  countIndex = Number.isFinite(position.number) ? ((Math.trunc(position.number) % 10) + 10) % 10 : 0;
}

// What a letter or number stamp shows, one entry per stamp.
function stampTokens(stroke, count) {
  if (stroke.s === 'numbers') { return (stroke.n || peekNumbers(count)).map(String); }
  return lettersIn(stroke.t || peekLetters(count));
}

function drawLetters(context, stroke, points, radius) {
  const letters = stampTokens(stroke, points.length / 2);
  const isTrail = points.length > 2;
  // Two-digit numbers get a slightly smaller size so they fit the same spot.
  const longest = letters.reduce((most, letter) => Math.max(most, letter.length), 1);
  context.font = `900 ${radius * (longest > 1 ? 1.45 : 1.9)}px ui-rounded, -apple-system, sans-serif`;
  context.textAlign = 'center';
  context.textBaseline = 'middle';
  context.lineJoin = 'round';
  context.lineWidth = radius * 0.14;
  context.strokeStyle = '#2B2B2B';
  for (let i = 0; i < points.length; i += 2) {
    const letter = letters[(i / 2) % Math.max(1, letters.length)] || 'A';
    const tilt = isTrail ? Math.sin(i * 0.85 + 0.6) * 12 : 0;
    context.save();
    context.translate(points[i], points[i + 1]);
    context.rotate(tilt * Math.PI / 180);
    context.fillText(letter, 0, radius * 0.08);
    context.strokeText(letter, 0, radius * 0.08);
    context.restore();
  }
}

function stampPath(stroke, points) {
  const radius = stroke.w * STAMP_SCALE;
  const shape = STAMP_PATHS.get(stroke.s) || STAMP_PATHS.get('star');
  const path = new Path2D();
  const isTrail = points.length > 2;
  for (let i = 0; i < points.length; i += 2) {
    // Stamps in a trail lean a little, differently along the way, as if placed by hand.
    // The tilt depends only on the position in the trail, so replays and reloads match.
    const tilt = isTrail ? Math.sin(i * 0.85 + 0.6) * 18 : 0;
    path.addPath(shape, new DOMMatrix().translate(points[i], points[i + 1]).rotate(tilt).scale(radius));
  }
  return path;
}

function drawStamp(context, stroke, points) {
  const radius = stroke.w * STAMP_SCALE;
  if (stroke.s === 'letters' || stroke.s === 'numbers') {
    drawLetters(context, stroke, points, radius);
    return;
  }
  const path = stampPath(stroke, points);
  context.fill(path);
  context.lineWidth = radius * 0.12;
  context.strokeStyle = '#2B2B2B';
  context.stroke(path);
}

// MARK: Mirror

// The page's own vertical middle, in art units; null for a page without a usable viewBox.
function mirrorAxis() {
  return pageBox.length === 4 && pageBox[2] > 0 ? pageBox[0] + pageBox[2] / 2 : null;
}

// The page's own horizontal middle, in art units.
function mirrorAxisY() {
  return pageBox.length === 4 && pageBox[3] > 0 ? pageBox[1] + pageBox[3] / 2 : null;
}

// The copies a mirrored stroke gets: flips across and down, or turns around the middle.
// One copy in 'two', three in 'four', five in 'six'.
function mirrorFlips() {
  if (mirrorMode === 'off' || mirrorAxis() === null) { return []; }
  if (mirrorMode === 'six' && mirrorAxisY() !== null) {
    return [1, 2, 3, 4, 5].map(step => ({ turn: step * Math.PI / 3 }));
  }
  if (mirrorMode === 'four' && mirrorAxisY() !== null) {
    return [{ across: true }, { down: true }, { across: true, down: true }];
  }
  return [{ across: true }];
}

function flipPoints(points, flip) {
  const axis = mirrorAxis();
  const axisY = mirrorAxisY();
  const moved = points.slice();
  const cos = flip.turn ? Math.cos(flip.turn) : 1;
  const sin = flip.turn ? Math.sin(flip.turn) : 0;
  for (let i = 0; i < moved.length; i += 2) {
    if (flip.turn && axis !== null && axisY !== null) {
      const dx = moved[i] - axis;
      const dy = moved[i + 1] - axisY;
      moved[i] = round2(axis + dx * cos - dy * sin);
      moved[i + 1] = round2(axisY + dx * sin + dy * cos);
      continue;
    }
    if (flip.across && axis !== null) { moved[i] = round2(axis * 2 - moved[i]); }
    if (flip.down && axisY !== null) { moved[i + 1] = round2(axisY * 2 - moved[i + 1]); }
  }
  return moved;
}

// The region under an art point, or null when the point is off screen (zoomed in) or there is no map yet.
function regionKeyAtArt(x, y) {
  if (!view || !regionMap) { return null; }
  const stageX = (view[0] * x + view[2] * y + view[4]) / ratio;
  const stageY = (view[1] * x + view[3] * y + view[5]) / ratio;
  const mapX = Math.floor(stageX * regionMap.ratio);
  const mapY = Math.floor(stageY * regionMap.ratio);
  if (mapX < 0 || mapY < 0 || mapX >= regionMap.width || mapY >= regionMap.height) { return null; }
  return regionKeys[regionIdNear(mapX, mapY)];
}

// A dashed line down the middle while a mirrored stroke is being drawn. Never in a snapshot:
// previews and saves only happen once no stroke is active.
function createMirrorLine() {
  const axis = mirrorAxis();
  if (axis === null) { return; }
  mirrorLine = document.createElementNS(SVG_NS, 'line');
  mirrorLine.setAttribute('data-snapshot-guide', '');
  mirrorLine.setAttribute('x1', axis);
  mirrorLine.setAttribute('x2', axis);
  mirrorLine.setAttribute('y1', pageBox[1]);
  mirrorLine.setAttribute('y2', pageBox[1] + pageBox[3]);
  mirrorLine.style.stroke = '#7078BD';
  mirrorLine.style.opacity = '0.55';
  mirrorLine.style.pointerEvents = 'none';
  mirrorLine.style.display = 'none';
  svg.appendChild(mirrorLine);
  // Four-way mirroring also shows the line across the middle.
  const axisY = mirrorAxisY();
  if (axisY === null) { return; }
  mirrorLineAcross = mirrorLine.cloneNode();
  mirrorLineAcross.setAttribute('x1', pageBox[0]);
  mirrorLineAcross.setAttribute('x2', pageBox[0] + pageBox[2]);
  mirrorLineAcross.setAttribute('y1', axisY);
  mirrorLineAcross.setAttribute('y2', axisY);
  svg.appendChild(mirrorLineAcross);
}

function showMirrorLine(visible) {
  if (!mirrorLine) { return; }
  if (visible) {
    mirrorLine.style.strokeWidth = `${2.5 * unitsPerPoint}`;
    mirrorLine.style.strokeDasharray = `${10 * unitsPerPoint} ${8 * unitsPerPoint}`;
  }
  mirrorLine.style.display = visible ? '' : 'none';
  if (mirrorLineAcross) {
    mirrorLineAcross.style.strokeWidth = mirrorLine.style.strokeWidth;
    mirrorLineAcross.style.strokeDasharray = mirrorLine.style.strokeDasharray;
    mirrorLineAcross.style.display = visible && mirrorMode !== 'two' ? '' : 'none';
  }
}

function unionRect(a, b) {
  const x = Math.min(a[0], b[0]);
  const y = Math.min(a[1], b[1]);
  return [x, y, Math.max(a[0] + a[2], b[0] + b[2]) - x, Math.max(a[1] + a[3], b[1] + b[3]) - y];
}

// The part two rectangles share, or null when they don't meet.
function intersectRect(a, b) {
  if (!a || !b) { return null; }
  const x = Math.max(a[0], b[0]);
  const y = Math.max(a[1], b[1]);
  const w = Math.min(a[0] + a[2], b[0] + b[2]) - x;
  const h = Math.min(a[1] + a[3], b[1] + b[3]) - y;
  return w > 0 && h > 0 ? [x, y, w, h] : null;
}

// MARK: Layers

function buildOutline() {
  outline = svg.cloneNode(true);
  outline.id = 'outline';
  outline.setAttribute('aria-hidden', 'true');
  const sources = svg.querySelectorAll('*');
  outline.querySelectorAll('*').forEach((copy, index) => {
    if (copy.tagName.toLowerCase() === 'style') {
      copy.remove();
      return;
    }
    const isRegion = copy.hasAttribute('data-region');
    copy.removeAttribute('data-region');
    if (isRegion || normalizeColor(getComputedStyle(sources[index]).fill) === WHITE) {
      copy.style.fill = 'none';
    }
  });
  layers.appendChild(outline);
}

function layout() {
  const rect = stage.getBoundingClientRect();
  if (!rect.width || !rect.height) { return; }
  stageLeft = rect.left;
  stageTop = rect.top;

  const size = `${rect.width}x${rect.height}x${window.devicePixelRatio}`;
  if (view && size === layoutSize) { return; }
  stopZoomAnimation(true);
  const anchor = resizeAnchor();
  endReplay();
  // Settle using the old coordinate transform before rotation or Split View changes it.
  settleDrawing();
  layoutSize = size;
  stageWidth = rect.width;
  stageHeight = rect.height;
  baseViewBoxAttr = marginViewBox();

  // Keep the detail under the center at the same screen scale through rotation or
  // window resizing. A whole-page view stays fitted to the whole page.
  zoomToken += 1;
  zoomPending = false;
  pinch = null;
  tap = null;
  zoom = zoomForResize(anchor);
  target = zoom;
  layers.style.transition = '';
  layers.style.transform = '';
  setViewBox(currentViewBox());
  postZoom();

  ratio = Math.min(window.devicePixelRatio || 1, Math.sqrt(MAX_CANVAS_PIXELS / (rect.width * rect.height)));
  const width = Math.round(rect.width * ratio);
  const height = Math.round(rect.height * ratio);
  [paintCanvas, liveCanvas].forEach(canvas => {
    canvas.width = width;
    canvas.height = height;
  });

  updateMatrices();
  liveRect = null;
  liveTail = null;
  refreshRegionMap();
  renderLive();
}

// Art-to-screen and art-to-canvas transforms for the current viewBox.
function updateMatrices() {
  // getScreenCTM includes CSS transforms, so measure without the gesture transform.
  const transform = layers.style.transform;
  layers.style.transform = '';
  const matrix = svg.getScreenCTM();
  layers.style.transform = transform;

  inverse = matrix.inverse();
  unitsPerPoint = 1 / Math.hypot(matrix.a, matrix.b);
  view = [
    matrix.a * ratio, matrix.b * ratio,
    matrix.c * ratio, matrix.d * ratio,
    (matrix.e - stageLeft) * ratio, (matrix.f - stageTop) * ratio
  ];
  [paint, live].forEach(context => {
    context.setTransform(view[0], view[1], view[2], view[3], view[4], view[5]);
    context.lineCap = 'round';
    context.lineJoin = 'round';
  });
}

// MARK: Region map

function refreshRegionMap() {
  const token = ++mapToken;
  mapPending = true;
  masks.clear();
  regionMapReady = regionMapFor(currentViewBox()).then(map => {
    if (token === mapToken) { setRegionMap(map); }
  });
}

function setRegionMap(map) {
  regionMap = map;
  masks.clear();
  mapPending = false;
  redrawPaint();
  // Specks too small to tap only drop out of the parts count once there is a map.
  postHistory();
  drainDeferredInput();
}

// The whole-page map is kept so zooming back out never waits for a rasterization.
async function regionMapFor(box) {
  const isBase = box === baseViewBoxAttr;
  if (isBase && baseMap && baseMap.key === layoutSize) { return baseMap.map; }
  const key = layoutSize;
  const map = await rasterizeRegions(box);
  if (isBase && key === layoutSize) { baseMap = { key, map }; }
  return map;
}

// Rasterizes the page with a unique flat color per region (no outlines, no antialiasing)
// so any pixel can be traced back to the region seen there.
async function rasterizeRegions(box) {
  const mapRatio = Math.min(1, Math.sqrt(MAX_MAP_PIXELS / (stageWidth * stageHeight)));
  const width = Math.max(1, Math.round(stageWidth * mapRatio));
  const height = Math.max(1, Math.round(stageHeight * mapRatio));

  try {
    const clone = svg.cloneNode(true);
    clone.removeAttribute('id');
    clone.removeAttribute('style');
    clone.setAttribute('viewBox', box);
    clone.setAttribute('width', width);
    clone.setAttribute('height', height);
    clone.querySelectorAll('style').forEach(element => element.remove());

    let index = 0;
    clone.querySelectorAll('*').forEach(element => {
      const owner = element.closest('[data-region]');
      if (owner === element) {
        index += 1;
        element.setAttribute('style', `fill:rgb(${(index % 20) * 12},${Math.floor(index / 20) * 12},0);stroke:none`);
        element.setAttribute('shape-rendering', 'crispEdges');
      } else if (owner) {
        element.setAttribute('style', 'fill:inherit;stroke:none');
        element.setAttribute('shape-rendering', 'crispEdges');
      } else if (SHAPES.has(element.tagName.toLowerCase())) {
        element.setAttribute('style', 'display:none');
      }
    });

    const image = new Image();
    image.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(clone));
    await image.decode();

    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, 0, 0, width, height);
    const pixels = new Uint32Array(context.getImageData(0, 0, width, height).data.buffer);

    const ids = new Uint8Array(width * height);
    const bounds = regionKeys.map(() => [Infinity, Infinity, -1, -1]);
    for (let y = 0, i = 0; y < height; y += 1) {
      for (let x = 0; x < width; x += 1, i += 1) {
        const pixel = pixels[i];
        let id = 0;
        if ((pixel >>> 24) >= 128) {
          id = Math.round((pixel & 255) / 12) + Math.round(((pixel >>> 8) & 255) / 12) * 20;
          if (id >= regionKeys.length) { id = 0; }
        }
        ids[i] = id;
        const bound = bounds[id];
        if (x < bound[0]) { bound[0] = x; }
        if (y < bound[1]) { bound[1] = y; }
        if (x > bound[2]) { bound[2] = x; }
        if (y > bound[3]) { bound[3] = y; }
      }
    }
    return { width, height, ratio: mapRatio, ids, bounds };
  } catch {
    // Without a map, strokes simply aren't clipped.
    return null;
  }
}

// Region id at a map pixel; on a thick outline (id 0) the closest region within reach wins.
function regionIdNear(x, y) {
  const { width, height, ids } = regionMap;
  const id = ids[y * width + x];
  if (id) { return id; }

  const reach = Math.max(2, Math.round(SNAP_POINTS * regionMap.ratio));
  let best = 0;
  let bestDistance = Infinity;
  for (let dy = -reach; dy <= reach; dy += 1) {
    const row = y + dy;
    if (row < 0 || row >= height) { continue; }
    for (let dx = -reach; dx <= reach; dx += 1) {
      const column = x + dx;
      if (column < 0 || column >= width) { continue; }
      const candidate = ids[row * width + column];
      const distance = dx * dx + dy * dy;
      if (candidate && distance < bestDistance) {
        best = candidate;
        bestDistance = distance;
      }
    }
  }
  return best;
}

function regionKeyAt(event) {
  if (regionMap) {
    const x = Math.floor((event.clientX - stageLeft) * regionMap.ratio);
    const y = Math.floor((event.clientY - stageTop) * regionMap.ratio);
    if (x >= 0 && y >= 0 && x < regionMap.width && y < regionMap.height) {
      return regionKeys[regionIdNear(x, y)];
    }
  }
  const region = event.target && event.target.closest ? event.target.closest('[data-region]') : null;
  return region ? region.dataset.region : '';
}

// An alpha mask covering exactly the pixels of one region, cropped to its bounding box.
function maskFor(key) {
  if (!regionMap || typeof key !== 'string') { return null; }

  const cached = masks.get(key);
  if (cached) {
    masks.delete(key);
    masks.set(key, cached);
    return cached;
  }

  const id = regionKeys.indexOf(key);
  const box = id >= 0 ? regionMap.bounds[id] : null;
  if (!box || box[2] < 0) { return null; }

  const [x, y] = box;
  const w = box[2] - x + 1;
  const h = box[3] - y + 1;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const context = canvas.getContext('2d');
  const image = context.createImageData(w, h);
  const alpha = new Uint32Array(image.data.buffer);
  const ids = regionMap.ids;
  for (let row = 0; row < h; row += 1) {
    const offset = (y + row) * regionMap.width + x;
    for (let column = 0; column < w; column += 1) {
      if (ids[offset + column] === id) { alpha[row * w + column] = 0xFF000000; }
    }
  }
  context.putImageData(image, 0, 0);

  const mask = { canvas, x, y, w, h };
  masks.set(key, mask);
  if (masks.size > MAX_MASKS) { masks.delete(masks.keys().next().value); }
  return mask;
}

// MARK: Rendering

function smoothPath(points) {
  const path = new Path2D();
  path.moveTo(points[0], points[1]);
  for (let i = 2; i < points.length - 2; i += 2) {
    path.quadraticCurveTo(points[i], points[i + 1], (points[i] + points[i + 2]) / 2, (points[i + 1] + points[i + 3]) / 2);
  }
  path.lineTo(points[points.length - 2], points[points.length - 1]);
  return path;
}

// Smooth a flat [x, y, x, y, ...] list with quadratic curves through midpoints; a stamp is drawn at its point.
function drawStroke(context, stroke, points = stroke.p) {
  if (points.length < 2) { return; }
  if (stroke.b === 'crayon' && !stroke.s) {
    drawCrayon(context, stroke, points);
    return;
  }
  tracePaint(context, stroke, points);
}

// Apple Pencil pressure: a width factor per point (stroke.f), with Pencil strokes only.
// Points past the recorded ones (predicted touches) keep the last factor.
function widthAt(stroke, index) {
  const factors = stroke.f;
  return stroke.w * (factors && factors.length ? factors[Math.min(index, factors.length - 1)] : 1);
}

// Light pressure is a little thinner than the chosen size, a firm press up to half again as wide.
function pressureFactor(event, previous) {
  // Pencil lift reports zero pressure; keep the last width instead of adding a fat tail.
  if (event.pressure === 0 && previous !== undefined) { return previous; }
  const pressure = event.pressure > 0 ? event.pressure : 0.5;
  const factor = 0.55 + Math.min(1, pressure) * 0.9;
  // Smoothed, so the width swells and thins instead of jittering with each sample.
  return round2(previous === undefined ? factor : previous * 0.7 + factor * 0.3);
}

function round2(value) {
  return Math.round(value * 100) / 100;
}

// Marker and crayon follow pressure, and so does the eraser; neon's glow and the dotted
// brush's spacing are drawn for one width, so they keep the chosen size.
function usesPressure(event, tool, brush) {
  return event.pointerType === 'pen' && (tool === 'eraser' || (tool === 'brush' && (brush === 'marker' || brush === 'crayon')));
}

// A pressure stroke is drawn piece by piece, each piece as wide as the pressure there.
// The pieces follow the same curves as a regular stroke, and round caps join them.
function traceVariable(context, stroke, points) {
  const count = points.length / 2;
  let fromX = points[0];
  let fromY = points[1];
  for (let i = 1; i < count; i += 1) {
    const x = points[i * 2];
    const y = points[i * 2 + 1];
    context.beginPath();
    context.moveTo(fromX, fromY);
    context.lineWidth = (widthAt(stroke, i - 1) + widthAt(stroke, i)) / 2;
    if (i < count - 1) {
      const midX = (x + points[i * 2 + 2]) / 2;
      const midY = (y + points[i * 2 + 3]) / 2;
      context.quadraticCurveTo(x, y, midX, midY);
      fromX = midX;
      fromY = midY;
    } else {
      context.lineTo(x, y);
    }
    context.stroke();
  }
}

// Magic brush: a rainbow trail whose hue moves along the stroke, from the stroke's own start hue (h),
// so a replay or a mirrored copy draws exactly the same colors. The selected paint is ignored.
function traceMagic(context, stroke, points) {
  const count = points.length / 2;
  const startHue = Number.isFinite(stroke.h) ? stroke.h : 0;
  const hueAt = distance => (startHue + distance / stroke.w * 14) % 360;
  context.lineWidth = stroke.w;
  if (count === 1) {
    context.fillStyle = `hsl(${startHue}, 90%, 55%)`;
    context.beginPath();
    context.arc(points[0], points[1], stroke.w / 2, 0, Math.PI * 2);
    context.fill();
    return;
  }
  let distance = 0;
  let fromX = points[0];
  let fromY = points[1];
  for (let i = 1; i < count; i += 1) {
    const x = points[i * 2];
    const y = points[i * 2 + 1];
    const toX = i < count - 1 ? (x + points[i * 2 + 2]) / 2 : x;
    const toY = i < count - 1 ? (y + points[i * 2 + 3]) / 2 : y;
    context.strokeStyle = `hsl(${hueAt(distance)}, 90%, 55%)`;
    context.beginPath();
    context.moveTo(fromX, fromY);
    if (i < count - 1) {
      context.quadraticCurveTo(x, y, toX, toY);
    } else {
      context.lineTo(toX, toY);
    }
    context.stroke();
    distance += Math.hypot(toX - fromX, toY - fromY);
    fromX = toX;
    fromY = toY;
  }
}

// The stroke in its paint and brush style, straight onto context.
function tracePaint(context, stroke, points) {
  if (stroke.b === 'magic' && !stroke.s) {
    traceMagic(context, stroke, points);
    return;
  }
  if (stroke.b === 'spray' && !stroke.s) {
    traceSpray(context, stroke, points);
    return;
  }
  if (stroke.b === 'sparkle' && !stroke.s) {
    traceSparkle(context, stroke, points);
    return;
  }
  const count = points.length / 2;
  const width = stroke.w;
  const style = canvasPaint(stroke.c);
  context.fillStyle = style;
  context.strokeStyle = style;
  if (stroke.s) {
    drawStamp(context, stroke, points);
    return;
  }

  context.save();
  if (stroke.b === 'neon') {
    // A pale core in a glow of the color, like a lit tube. shadowBlur is in device pixels.
    const glow = paintParts(stroke.c).color;
    const core = shade(glow, 0.6);
    context.shadowColor = glow;
    context.shadowBlur = width * Math.abs(view[0]) * 0.9;
    context.fillStyle = core;
    context.strokeStyle = core;
  } else if (stroke.b === 'dotted') {
    // Zero-length dashes with round caps are dots one brush-width wide.
    context.setLineDash([0, width * 1.7]);
  } else if (stroke.b === 'dashed') {
    // Round-ended dashes about a brush-width long with a gap between, like a path on a treasure map.
    context.setLineDash([width * 1.2, width * 1.1]);
  } else if (stroke.b === 'chalk') {
    // Chalk skips along the page: short dashes with tiny gaps, a little see-through, on flat ends.
    context.globalAlpha = 0.8;
    context.lineCap = 'butt';
    context.setLineDash([width * 0.55, width * 0.09]);
  } else if (stroke.b === 'highlighter') {
    // A flat, see-through chisel tip, like a highlighter pen.
    context.globalAlpha = 0.4;
    context.lineCap = 'butt';
    context.lineJoin = 'bevel';
  } else if (stroke.b === 'watercolor') {
    // See-through paint with a soft edge. A stroke is one path, so it never darkens where it
    // crosses itself; strokes laid over each other deepen, like layers of real watercolor.
    context.globalAlpha = 0.45;
    context.shadowColor = paintParts(stroke.c).color;
    context.shadowBlur = width * Math.abs(view[0]) * 0.4;
  }
  context.beginPath();

  if (count === 1) {
    context.arc(points[0], points[1], widthAt(stroke, 0) / 2, 0, Math.PI * 2);
    context.fill();
  } else if (stroke.f) {
    traceVariable(context, stroke, points);
  } else {
    context.lineWidth = width;
    context.stroke(smoothPath(points));
  }
  context.restore();
}

// MARK: Spray

// drawBounds in art units, grown by pad, as [left, top, right, bottom]; null when the whole page is drawn.
function artBounds(pad) {
  if (!drawBounds || !view || !view[0] || !view[3]) { return null; }
  const x0 = (drawBounds[0] - view[4]) / view[0];
  const x1 = (drawBounds[0] + drawBounds[2] - view[4]) / view[0];
  const y0 = (drawBounds[1] - view[5]) / view[3];
  const y1 = (drawBounds[1] + drawBounds[3] - view[5]) / view[3];
  return [Math.min(x0, x1) - pad, Math.min(y0, y1) - pad, Math.max(x0, x1) + pad, Math.max(y0, y1) + pad];
}

// A puff of specks around the path, thickest in the middle, like a spray can.
// The specks come from a seed per stroke, so redraws, replays and reloads look the same.
// Speck radius is artwork geometry, not a minimum recomputed at the current zoom.
// Older spray strokes acquire a stable radius on their first render, after layout.
function sprayDot(stroke) {
  if (Number.isFinite(stroke.d) && stroke.d > 0) { return stroke.d; }
  const dot = Math.max(stroke.w * 0.07, Math.min(stroke.w * 0.4, 0.8 / baseFit().k));
  if (view) { stroke.d = dot; }
  return dot;
}

function traceSpray(context, stroke, points) {
  const width = stroke.w;
  const reach = width * 0.8;
  const dot = sprayDot(stroke);
  const spacing = width * 0.2;
  let seed = ((stroke.q || 1) * 9973) % 2147483647 || 1;
  const random = () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
  const path = new Path2D();
  // Every speck still takes its turn with the random numbers, so the ones drawn are the same either way.
  const box = artBounds(dot * 1.4);
  const puff = (x, y, count) => {
    for (let i = 0; i < count; i += 1) {
      // A power above one packs specks toward the middle without leaving the edge bare.
      const angle = random() * Math.PI * 2;
      const distance = reach * Math.pow(random(), 1.4);
      const size = dot * (0.6 + random() * 0.8);
      const px = x + Math.cos(angle) * distance;
      const py = y + Math.sin(angle) * distance;
      if (box && (px < box[0] || py < box[1] || px > box[2] || py > box[3])) { continue; }
      path.moveTo(px + size, py);
      path.arc(px, py, size, 0, Math.PI * 2);
    }
  };
  if (points.length === 2) {
    puff(points[0], points[1], 60);
  } else {
    let carry = 0;
    for (let i = 2; i < points.length; i += 2) {
      const x0 = points[i - 2], y0 = points[i - 1], x1 = points[i], y1 = points[i + 1];
      const length = Math.hypot(x1 - x0, y1 - y0);
      let t = carry;
      while (t <= length) {
        const k = length ? t / length : 0;
        puff(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, 12);
        t += spacing;
      }
      carry = t - length;
    }
  }
  context.fillStyle = canvasPaint(stroke.c);
  context.fill(path);
}

// MARK: Sparkle

// The corners of the sparkle stamp's four-point star, as x, y pairs around 0,0.
const SPARKLE_CORNERS = starPath(0, 0, 1, 0.28, 4).match(/-?\d+\.\d+/g).map(Number);

// Little four-point stars scattered along the path, each turned and sized a bit differently.
// Like the spray, they come from a seed per stroke, so redraws, replays and reloads look the same.
function traceSparkle(context, stroke, points) {
  const width = stroke.w;
  let seed = ((stroke.q || 1) * 7919) % 2147483647 || 1;
  const random = () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
  const path = new Path2D();
  const box = artBounds(width * 0.38);
  const scatter = (x, y) => {
    const angle = random() * Math.PI * 2;
    const distance = width * 0.5 * Math.sqrt(random());
    const size = width * (0.16 + random() * 0.22);
    const turn = random() * Math.PI / 2;
    const cx = x + Math.cos(angle) * distance;
    const cy = y + Math.sin(angle) * distance;
    if (box && (cx < box[0] || cy < box[1] || cx > box[2] || cy > box[3])) { return; }
    // The sparkle stamp's star, turned and sized, corner by corner: a matrix and a copied path
    // for each star made a long trail many times slower to build than to paint.
    const cos = Math.cos(turn) * size;
    const sin = Math.sin(turn) * size;
    for (let i = 0; i < SPARKLE_CORNERS.length; i += 2) {
      const px = cx + SPARKLE_CORNERS[i] * cos - SPARKLE_CORNERS[i + 1] * sin;
      const py = cy + SPARKLE_CORNERS[i] * sin + SPARKLE_CORNERS[i + 1] * cos;
      if (i) { path.lineTo(px, py); } else { path.moveTo(px, py); }
    }
    path.closePath();
  };
  if (points.length === 2) {
    for (let i = 0; i < 5; i += 1) { scatter(points[0], points[1]); }
  } else {
    const spacing = width * 0.35;
    let carry = 0;
    for (let i = 2; i < points.length; i += 2) {
      const x0 = points[i - 2], y0 = points[i - 1], x1 = points[i], y1 = points[i + 1];
      const length = Math.hypot(x1 - x0, y1 - y0);
      let t = carry;
      while (t <= length) {
        const k = length ? t / length : 0;
        scatter(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k);
        t += spacing;
      }
      carry = t - length;
    }
  }
  context.fillStyle = canvasPaint(stroke.c);
  context.fill(path);
}

// MARK: Crayon

let grainPattern = null;
let grainRatio = 0;

// Crayon is drawn on a scratch canvas, has grainy specks knocked out of it, and is copied over,
// so the paper or the color underneath shows through like wax on paper.
function drawCrayon(context, stroke, points) {
  let rect = intersectRect(pixelRect(strokeRect(stroke, points)), canvasRect(context));
  if (drawBounds) { rect = intersectRect(rect, drawBounds); }
  if (!rect) { return; }
  const scratch = scratchFor('crayon', rect);
  tracePaint(scratch, stroke, points);

  // The grain stays where it is on the page, wherever this piece of it sits.
  scratch.save();
  scratch.setTransform(1, 0, 0, 1, -rect[0], -rect[1]);
  scratch.globalCompositeOperation = 'destination-out';
  scratch.fillStyle = grain();
  scratch.fillRect(rect[0], rect[1], rect[2], rect[3]);
  scratch.restore();

  copyCanvas(scratch, context, rect);
}

// Random specks of transparency, the same every time, about one point across on any screen.
function grain() {
  if (grainPattern && grainRatio === ratio) { return grainPattern; }
  const size = 96;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const context = canvas.getContext('2d');
  const image = context.createImageData(size, size);
  let seed = 11;
  const random = () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
  for (let i = 0; i < size * size; i += 1) {
    const roll = random();
    image.data[i * 4 + 3] = roll < 0.24 ? 150 + random() * 105 : roll * 45;
  }
  context.putImageData(image, 0, 0);
  grainPattern = paint.createPattern(canvas, 'repeat');
  grainPattern.setTransform(new DOMMatrix().scale(Math.max(1, ratio * 1.2)));
  grainRatio = ratio;
  return grainPattern;
}

// Device-pixel rectangle covered by a stroke or stamp.
function strokeRect(stroke, points) {
  let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
  for (let i = 0; i < points.length; i += 2) {
    if (points[i] < minX) { minX = points[i]; }
    if (points[i] > maxX) { maxX = points[i]; }
    if (points[i + 1] < minY) { minY = points[i + 1]; }
    if (points[i + 1] > maxY) { maxY = points[i + 1]; }
  }
  // Neon's glow reaches about a brush-width past the stroke (its faintest edge a little further, and
  // anything left outside this box would never be cleared), watercolor's soft edge a little less;
  // a firm press widens it.
  let widest = 1;
  if (stroke.f) { stroke.f.forEach(factor => { if (factor > widest) { widest = factor; } }); }
  const extent = stroke.s ? stroke.w * STAMP_SCALE * STAMP_REACH : stroke.b === 'spray' ? stroke.w * 0.8 + sprayDot(stroke) * 1.4 : stroke.w / 2 * widest * (stroke.b === 'neon' ? 3.4 : stroke.b === 'sparkle' ? 2.2 : stroke.b === 'watercolor' ? 2.6 : 1);
  const pad = extent * Math.abs(view[0]) + 2;
  return [minX * view[0] + view[4] - pad, minY * view[3] + view[5] - pad, (maxX - minX) * view[0] + pad * 2, (maxY - minY) * view[3] + pad * 2];
}

function maskRect(mask) {
  const scale = ratio / regionMap.ratio;
  return [mask.x * scale - 1, mask.y * scale - 1, mask.w * scale + 2, mask.h * scale + 2];
}

// Snap a rectangle to whole pixels inside the canvas; WebKit rejects out-of-bounds source rects.
function pixelRect(rect) {
  const x0 = Math.max(0, Math.floor(rect[0]));
  const y0 = Math.max(0, Math.floor(rect[1]));
  const x1 = Math.min(liveCanvas.width, Math.ceil(rect[0] + rect[2]));
  const y1 = Math.min(liveCanvas.height, Math.ceil(rect[1] + rect[3]));
  return x1 > x0 && y1 > y0 ? [x0, y0, x1 - x0, y1 - y0] : null;
}

// MARK: Scratch canvases

// Copying one canvas onto another costs WebKit as much as the whole source canvas whenever the source
// has changed since its last copy, however small the copied piece: 14 ms for a page-sized canvas on
// an iPad. So anything clipped or textured on the way to the page goes through a scratch canvas only
// as big as the piece being made, never through a page-sized one.
const scratches = new Map();
const PAGE_ORIGIN = [0, 0];

// A clear canvas covering rect (whole device pixels of the page), set up to draw strokes like the
// paint canvas. Each name is its own canvas, so a crayon stroke can be made while another piece waits.
function scratchFor(name, rect) {
  let context = scratches.get(name);
  if (!context) {
    context = document.createElement('canvas').getContext('2d');
    scratches.set(name, context);
  }
  const canvas = context.canvas;
  if (canvas.width !== rect[2] || canvas.height !== rect[3]) {
    canvas.width = rect[2];
    canvas.height = rect[3];
  } else {
    context.setTransform(1, 0, 0, 1, 0, 0);
    context.clearRect(0, 0, rect[2], rect[3]);
  }
  context.origin = [rect[0], rect[1]];
  context.setTransform(view[0], view[1], view[2], view[3], view[4] - rect[0], view[5] - rect[1]);
  context.lineCap = 'round';
  context.lineJoin = 'round';
  return context;
}

// Neon's glow and watercolor's soft edge are blurred from the stroke around them. A scratch for such
// a stroke is this many pixels bigger all round than the piece that is kept, so the glow just inside
// the piece is made from all of the stroke near it.
function glowMargin(stroke) {
  if (stroke.s || (stroke.b !== 'neon' && stroke.b !== 'watercolor')) { return 0; }
  return Math.ceil(stroke.w * Math.abs(view[0]) * (stroke.b === 'neon' ? 0.9 : 0.4)) + 2;
}

// rect grown by margin on every side, kept to whole pixels on the page.
function grownRect(rect, margin) {
  return margin ? pixelRect([rect[0] - margin, rect[1] - margin, rect[2] + margin * 2, rect[3] + margin * 2]) : rect;
}

// Where a canvas's first pixel sits on the page: 0,0 for the paint and live canvases.
function originOf(context) {
  return context.origin || PAGE_ORIGIN;
}

// The page pixels a canvas covers.
function canvasRect(context) {
  const origin = originOf(context);
  return [origin[0], origin[1], context.canvas.width, context.canvas.height];
}

// Copies a piece of the page (rect, in page pixels) from one canvas to the same place on another.
function copyCanvas(source, target, rect, operation = 'source-over') {
  const pixels = intersectRect(intersectRect(pixelRect(rect), canvasRect(source)), canvasRect(target));
  if (!pixels) { return; }
  const from = originOf(source);
  const to = originOf(target);
  target.save();
  target.setTransform(1, 0, 0, 1, 0, 0);
  target.globalCompositeOperation = operation;
  target.drawImage(source.canvas, pixels[0] - from[0], pixels[1] - from[1], pixels[2], pixels[3],
    pixels[0] - to[0], pixels[1] - to[1], pixels[2], pixels[3]);
  target.restore();
}

// rect is in page pixels; without one the whole canvas is cleared.
function clearRect(context, rect) {
  context.save();
  context.setTransform(1, 0, 0, 1, 0, 0);
  if (rect) {
    const origin = originOf(context);
    context.clearRect(rect[0] - origin[0], rect[1] - origin[1], rect[2], rect[3]);
  } else {
    context.clearRect(0, 0, context.canvas.width, context.canvas.height);
  }
  context.restore();
}

// Keeps (destination-in) or removes (destination-out) the mask's pixels, optionally only inside clipRect
// (in page pixels).
function composite(context, mask, operation, clipRect) {
  const scale = ratio / regionMap.ratio;
  const origin = originOf(context);
  let x = 0;
  let y = 0;
  let w = mask.w;
  let h = mask.h;
  context.save();
  context.setTransform(1, 0, 0, 1, -origin[0], -origin[1]);
  if (clipRect) {
    context.beginPath();
    context.rect(clipRect[0], clipRect[1], clipRect[2], clipRect[3]);
    context.clip();
    // Drawing a mask costs as much as the piece of it that is drawn, clipped away or not, and a big
    // part's mask is most of the page. Only the piece under the clip is drawn, with a margin so the
    // smoothing at the piece's own edge falls outside the clip.
    x = Math.max(0, Math.floor(clipRect[0] / scale - mask.x) - 2);
    y = Math.max(0, Math.floor(clipRect[1] / scale - mask.y) - 2);
    w = Math.min(mask.w, Math.ceil((clipRect[0] + clipRect[2]) / scale - mask.x) + 2) - x;
    h = Math.min(mask.h, Math.ceil((clipRect[1] + clipRect[3]) / scale - mask.y) + 2) - y;
  }
  if (w > 0 && h > 0) {
    context.globalCompositeOperation = operation;
    context.drawImage(mask.canvas, x, y, w, h, (mask.x + x) * scale, (mask.y + y) * scale, w * scale, h * scale);
  } else if (operation === 'destination-in') {
    // The clip misses the mask altogether: nothing under it is kept.
    context.clearRect(clipRect[0], clipRect[1], clipRect[2], clipRect[3]);
  }
  context.restore();
}

// The whole stroke on the live canvas, kept inside its region. Returns the box it may have touched.
function drawToLive(stroke, points) {
  drawStroke(live, stroke, points);
  const rect = strokeRect(stroke, points);
  const mask = maskFor(stroke.r);
  if (mask) { composite(live, mask, 'destination-in', rect); }
  return rect;
}

function commitStroke(stroke) {
  const mask = mapPending ? null : maskFor(stroke.r);
  if (!mask) {
    drawUnclipped(stroke);
    return;
  }
  // Clipped on a scratch the size of what the stroke can show: its own box, inside its region's.
  const rect = intersectRect(pixelRect(strokeRect(stroke, stroke.p)), pixelRect(maskRect(mask)));
  if (!rect) { return; }
  const scratch = scratchFor('part', grownRect(rect, glowMargin(stroke)));
  drawStroke(scratch, stroke);
  composite(scratch, mask, 'destination-in', rect);
  copyCanvas(scratch, paint, rect);
}

// MARK: Eraser marks

// An eraser mark is white paint, so it also rubs out the fill under it. A fill made after it shows
// through: there the mark only takes away the brush paint. stroke.e is the last order it was made
// after, so any fill with a later order covers it, and undoing that fill uncovers it again.

// The parts each eraser mark was last drawn as covered in, to redraw only when that changes.
const drawnCoverage = new WeakMap();

// During a replay, only what has been shown so far counts.
let replayStrokes = null;
let replayFills = null;

// The plain white, unclipped marks only the eraser makes (brush strokes always have a region).
function isEraserMark(stroke) {
  return stroke.r === undefined && !stroke.s && !stroke.b && stroke.c === WHITE;
}

function coversMark(id, stroke) {
  return stroke.e !== undefined && (fillOrder.get(id) || 0) > stroke.e && (!replayFills || replayFills.has(id));
}

// The parts near an eraser mark whose fill is newer than it; nothing without a region map.
function coveredParts(stroke) {
  if (stroke.e === undefined || !regionMap || mapPending || !view) { return []; }
  const [x, y, w, h] = strokeRect(stroke, stroke.p);
  const scale = regionMap.ratio / ratio;
  return regionKeys.filter((key, id) => {
    if (!key || !coversMark(key, stroke)) { return false; }
    const box = regionMap.bounds[id];
    return box && box[2] >= 0 && box[0] <= (x + w) * scale && box[2] + 1 >= x * scale
      && box[1] <= (y + h) * scale && box[3] + 1 >= y * scale;
  });
}

function drawUnclipped(stroke) {
  const covered = coveredParts(stroke);
  if (stroke.e !== undefined) { drawnCoverage.set(stroke, covered.join(' ')); }
  if (!covered.length) {
    drawStroke(paint, stroke);
    return;
  }
  const rect = pixelRect(strokeRect(stroke, stroke.p));
  if (!rect) { return; }
  // White everywhere the fill isn't newer...
  const scratch = scratchFor('part', rect);
  drawStroke(scratch, stroke);
  covered.forEach(key => composite(scratch, maskFor(key), 'destination-out', rect));
  copyCanvas(scratch, paint, rect);
  // ...and a hole in the brush paint where it is.
  covered.forEach(key => {
    const mask = maskFor(key);
    const part = intersectRect(rect, pixelRect(maskRect(mask)));
    if (!part) { return; }
    const hole = scratchFor('part', part);
    drawStroke(hole, stroke);
    composite(hole, mask, 'destination-in', part);
    copyCanvas(hole, paint, part, 'destination-out');
  });
}

// Call after fills change: redraws the paint if an eraser mark is now covered, or no longer is.
function refreshEraserMarks() {
  if (!view || mapPending) { return; }
  const stale = (replayStrokes || strokes).some(stroke => stroke.e !== undefined
    && drawnCoverage.get(stroke) !== coveredParts(stroke).join(' '));
  if (stale) { redrawPaint(); }
}

// Whether filling a part changes anything: a new color, or the same one over an erased bit.
function wouldFill(id, color) {
  if (fillOf(id) !== color) { return true; }
  return color !== WHITE && strokes.some(stroke => stroke.e !== undefined
    && !coversMark(id, stroke) && markTouchesPart(stroke, id));
}

// Whether a mark really reaches into a part, looking along its path at its middle and edges.
function markTouchesPart(stroke, id) {
  const index = regionKeys.indexOf(id);
  if (index < 1 || !regionMap || mapPending || !view) { return false; }
  const scale = regionMap.ratio / ratio;
  const points = stroke.p;
  for (let i = 0; i < points.length; i += 2) {
    const from = Math.max(0, i - 2);
    const radius = widthAt(stroke, i / 2) / 2 * 0.9;
    const steps = Math.max(1, Math.ceil(Math.hypot(points[i] - points[from], points[i + 1] - points[from + 1]) / Math.max(radius, 0.1)));
    for (let step = 1; step <= steps; step += 1) {
      const x = points[from] + (points[i] - points[from]) * step / steps;
      const y = points[from + 1] + (points[i + 1] - points[from + 1]) * step / steps;
      for (let side = 0; side <= 8; side += 1) {
        const reach = side ? radius : 0;
        const column = Math.floor(((x + Math.cos(side * Math.PI / 4) * reach) * view[0] + view[4]) * scale);
        const row = Math.floor(((y + Math.sin(side * Math.PI / 4) * reach) * view[3] + view[5]) * scale);
        if (column >= 0 && row >= 0 && column < regionMap.width && row < regionMap.height
            && regionMap.ids[row * regionMap.width + column] === index) { return true; }
      }
    }
  }
  return false;
}

// Draws a region's strokes on a scratch canvas, clips them once, and copies them down.
// The scratch is as big as the strokes reach inside the region, so a few marks in a big part stay cheap.
function compositeRegion(mask, list) {
  let reach = null;
  list.forEach(stroke => {
    const rect = strokeRect(stroke, stroke.p);
    reach = reach ? unionRect(reach, rect) : rect;
  });
  const rect = reach && intersectRect(pixelRect(reach), pixelRect(maskRect(mask)));
  if (!rect) { return; }
  const margin = list.reduce((most, stroke) => Math.max(most, glowMargin(stroke)), 0);
  const scratch = scratchFor('part', grownRect(rect, margin));
  list.forEach(stroke => drawStroke(scratch, stroke));
  composite(scratch, mask, 'destination-in', rect);
  copyCanvas(scratch, paint, rect);
}

function redrawPaint() {
  if (!view || mapPending) { return; }
  clearRect(paint);

  // Regions never overlap, so strokes can be grouped per region and clipped once per group.
  // An unclipped stroke (a stamp) lands on top of everything before it, so pending groups go down first.
  let groups = new Map();
  const flush = () => {
    groups.forEach(({ mask, list }) => compositeRegion(mask, list));
    groups = new Map();
  };
  (replayStrokes || strokes).forEach(stroke => {
    const mask = maskFor(stroke.r);
    if (!mask) {
      flush();
      drawUnclipped(stroke);
      return;
    }
    if (!groups.has(stroke.r)) { groups.set(stroke.r, { mask, list: [] }); }
    groups.get(stroke.r).list.push(stroke);
  });
  flush();
  if (active) { renderLive(); }
}

// Undo only touches the undone stroke's region instead of repainting the whole drawing.
function redrawRegion(key) {
  const mask = mapPending ? null : maskFor(key);
  if (!mask) {
    redrawPaint();
    return;
  }
  composite(paint, mask, 'destination-out');
  compositeRegion(mask, strokes.filter(stroke => typeof stroke.r !== 'string' || stroke.r === key));
}

function clearLive() {
  liveTail = null;
  if (!liveRect) { return; }
  clearRect(live, liveRect);
  liveRect = null;
}

function requestLiveFrame() {
  if (frameRequested) { return; }
  frameRequested = true;
  requestAnimationFrame(renderLive);
}

// One stroke of the frame (the artist's own, or a mirrored copy) inside pixels, a box of page pixels.
// The artist's own goes straight onto the live canvas. A mirrored copy is clipped to its region on a
// scratch first, so clipping it can't cut into the original where the two overlap near the middle.
function drawLiveLayer(layer, isCopy, pixels) {
  const mask = maskFor(layer.stroke.r);
  const onScratch = isCopy;
  const context = onScratch ? scratchFor('part', pixels) : live;
  if (!onScratch) {
    live.save();
    live.setTransform(1, 0, 0, 1, 0, 0);
    live.beginPath();
    live.rect(pixels[0], pixels[1], pixels[2], pixels[3]);
    live.clip();
    live.setTransform(view[0], view[1], view[2], view[3], view[4], view[5]);
  }
  drawBounds = onScratch ? canvasRect(context) : pixels;
  try {
    drawStroke(context, layer.stroke, layer.points);
  } finally {
    drawBounds = null;
    if (!onScratch) { live.restore(); }
  }
  if (mask) { composite(context, mask, 'destination-in', pixels); }
  if (onScratch) { copyCanvas(context, live, pixels); }
}

// Whether any stretch of a stroke comes near a box of page pixels. Each curve bends around one point
// between its two neighbors, so the points are checked three at a time by the box around them: this
// can say yes for a near miss, never no for a stroke that paints there.
function strokeReaches(stroke, points, pixels) {
  const pad = strokeRect(stroke, points.slice(0, 2))[2] / 2;
  const left = pixels[0] - pad;
  const top = pixels[1] - pad;
  const right = pixels[0] + pixels[2] + pad;
  const bottom = pixels[1] + pixels[3] + pad;
  let x1 = points[0] * view[0] + view[4];
  let y1 = points[1] * view[3] + view[5];
  let x2 = x1;
  let y2 = y1;
  for (let i = 0; i < points.length; i += 2) {
    const x = points[i] * view[0] + view[4];
    const y = points[i + 1] * view[3] + view[5];
    if (Math.max(x, x1, x2) >= left && Math.min(x, x1, x2) <= right
        && Math.max(y, y1, y2) >= top && Math.min(y, y1, y2) <= bottom) { return true; }
    x2 = x1;
    y2 = y1;
    x1 = x;
    y1 = y;
  }
  return false;
}

// How many of a stroke's last points the next point can still reshape: the curve into the last
// point is redrawn once the stroke goes on past it.
const LIVE_TAIL_POINTS = 3;

// The stroke in progress. The first frame draws all of it. After that only its end can have
// changed (new points, a new guess at where the Pencil is heading, a firmer press on the last
// point), so only the box around the end is cleared and redrawn, with the whole stroke drawn
// through that box so dashes, glow, see-through paint and crossings come out as they would in one go.
// A long scribble then costs the same each frame as a short one.
function renderLive() {
  frameRequested = false;
  if (!active || !view) {
    clearLive();
    return;
  }

  const stroke = active.stroke;
  // Predicted touches would put stamps where the finger hasn't been yet.
  const points = active.predicted.length && !stroke.s ? stroke.p.concat(active.predicted) : stroke.p;
  const layers = [{ stroke, points }];
  (active.mirrors || []).forEach(copy => layers.push({ stroke: copy.stroke, points: flipPoints(points, copy.flip) }));
  // A stamp trail is short, and a number trail resizes every stamp when it reaches 10: always whole.
  // So are neon and watercolor: WebKit blurs their glow a little differently for each box it is
  // drawn through, which shows as seams in see-through paint.
  const whole = !liveTail || stroke.s || stroke.b === 'neon' || stroke.b === 'watercolor' || liveTail.stroke !== stroke || liveTail.view !== view
    || liveTail.map !== regionMap || liveTail.ends.length !== layers.length;
  if (whole) { clearLive(); }

  const count = stroke.p.length / 2;
  const from = whole ? 0 : Math.max(0, liveTail.count - LIVE_TAIL_POINTS) * 2;
  const keep = Math.max(0, count - LIVE_TAIL_POINTS) * 2;
  const ends = [];
  const reaches = [];
  const changed = layers.map((layer, index) => {
    const rect = strokeRect(layer.stroke, from ? layer.points.slice(from) : layer.points);
    // Where this frame's end is, to clear next time: the predicted points will be somewhere else.
    ends.push(keep === from ? rect : strokeRect(layer.stroke, layer.points.slice(keep)));
    const box = whole ? rect : unionRect(liveTail.ends[index], rect);
    reaches.push(whole ? box : unionRect(liveTail.reaches[index], box));
    liveRect = liveRect ? unionRect(liveRect, box) : box;
    return pixelRect(box);
  });

  if (whole) {
    layers.forEach((layer, index) => {
      if (changed[index]) { drawLiveLayer(layer, index > 0, changed[index]); }
    });
  } else {
    // A changed box is redrawn from nothing, so every stroke that reaches into it is drawn again
    // there, in the usual order: near the middle a stroke and its mirrored copies overlap.
    changed.forEach((pixels, index) => {
      if (!pixels) { return; }
      clearRect(live, pixels);
      layers.forEach((layer, other) => {
        if (other === index || (intersectRect(reaches[other], pixels) && strokeReaches(layer.stroke, layer.points, pixels))) {
          drawLiveLayer(layer, other > 0, pixels);
        }
      });
    });
  }
  liveTail = { stroke, view, map: regionMap, count, ends, reaches };
}

// MARK: Fills

// The order things were colored in, for "Watch it again". Fills and strokes share one counter;
// strokes keep theirs as q, fills (whose map only holds the latest color) keep theirs here.
const fillOrder = new Map();
let nextOrder = 1;

function fillOf(id) {
  return fills.get(id) || WHITE;
}

function setFill(id, color) {
  const region = regions.get(id);
  if (!region) { return; }
  stopRipple(id);
  stopMissingBlinks(id);
  region.style.fill = fillValue(color);
  if (color === WHITE) {
    fills.delete(id);
    fillOrder.delete(id);
  } else {
    fills.set(id, color);
    fillOrder.set(id, nextOrder++);
  }
  if (numbersOn) { refreshNumber(id); }
  relabelRegion(id);
}

// Restore a fill without moving it to the end of the replay timeline.
function restoreFill(id, color, order) {
  setFill(id, color);
  if (fills.has(id) && Number.isFinite(order)) { fillOrder.set(id, order); }
}

// origin is the art point the artist tapped; the new color spreads out from there.
function fillRegion(region, color, origin) {
  const id = region.dataset.region;
  const previous = fillOf(id);
  const previousOrder = fillOrder.get(id);
  if (!wouldFill(id, color)) { return false; }
  setFill(id, color);
  refreshEraserMarks();
  if (origin) {
    startRipple(id, previous, color, origin);
    // The paint picks the note; the eraser clearing a fill keeps the plain pop.
    post(color === WHITE ? { kind: 'sound', name: 'fill' } : { kind: 'sound', name: 'fill', paint: color });
  }
  record({ kind: 'fill', id, previous, next: color, previousOrder, nextOrder: fillOrder.get(id) });
  announceIfComplete();
  return true;
}

// The first time every part of a picture has a fill, Swift celebrates; once per visit, so undo
// and redo don't set it off again. The blank page has a single region and never counts.
let completeAnnounced = false;
const MIN_TAPPABLE_MAP_PIXELS = 100;

function announceIfComplete() {
  if (completeAnnounced || regions.size < 2) { return; }
  if (!tappableRegionKeys().every(key => fills.has(key))) { return; }
  completeAnnounced = true;
  post({ kind: 'complete' });
}

// Parts a finger can actually tap: some art draws a region entirely under another one,
// and a speck smaller than a fingertip shouldn't stand between the artist and the confetti.
function tappableRegionKeys() {
  const map = baseMap && baseMap.map;
  if (!map) { return [...regions.keys()]; }
  return regionKeys.filter((key, id) => {
    if (!key || !regions.has(key)) { return false; }
    const box = map.bounds[id];
    return box && box[2] >= 0 && (box[2] - box[0] + 1) * (box[3] - box[1] + 1) >= MIN_TAPPABLE_MAP_PIXELS;
  });
}

// MARK: Fill ripple

const ripples = new Map();
let rippleCount = 0;

// A circle of the new color, clipped to the region and kept just above it, so brush paint and
// outlines stay on top while it grows; the region itself takes the color once it is covered.
function startRipple(id, previous, color, origin) {
  if (reducedMotion && reducedMotion.matches) { return; }
  const region = regions.get(id);
  let box = null;
  try {
    box = region.getBBox();
  } catch {
    return;
  }
  if (!box || !box.width || !box.height) { return; }

  const corners = [[box.x, box.y], [box.x + box.width, box.y], [box.x, box.y + box.height], [box.x + box.width, box.y + box.height]];
  const radius = Math.max(...corners.map(([x, y]) => Math.hypot(x - origin[0], y - origin[1])));

  const clip = document.createElementNS(SVG_NS, 'clipPath');
  clip.id = `ripple-${++rippleCount}`;
  // Keep the region's geometry, including holes and local transforms. A bare
  // path copied without its even-odd rule briefly floods holes during feedback.
  const shape = region.cloneNode(true);
  shape.removeAttribute('id');
  shape.removeAttribute('data-region');
  shape.setAttribute('aria-hidden', 'true');
  shape.style.fill = '#000000';
  shape.style.stroke = 'none';
  shape.style.clipRule = getComputedStyle(region).fillRule;
  clip.appendChild(shape);

  const circle = document.createElementNS(SVG_NS, 'circle');
  circle.setAttribute('cx', origin[0]);
  circle.setAttribute('cy', origin[1]);
  circle.setAttribute('r', 0);
  circle.setAttribute('clip-path', `url(#${clip.id})`);
  circle.style.fill = fillValue(color);
  circle.style.pointerEvents = 'none';

  svg.appendChild(clip);
  region.after(circle);
  region.style.fill = fillValue(previous);

  const ripple = { circle, clip, frame: 0 };
  ripples.set(id, ripple);
  const start = performance.now();
  const step = now => {
    const progress = Math.min(1, (now - start) / RIPPLE_MS);
    circle.setAttribute('r', radius * (1 - Math.pow(1 - progress, 3)));
    if (progress < 1) {
      ripple.frame = requestAnimationFrame(step);
    } else {
      stopRipple(id);
    }
  };
  ripple.frame = requestAnimationFrame(step);
}

function stopRipple(id) {
  const ripple = ripples.get(id);
  if (!ripple) { return; }
  ripples.delete(id);
  cancelAnimationFrame(ripple.frame);
  ripple.circle.remove();
  ripple.clip.remove();
  const region = regions.get(id);
  if (region) { region.style.fill = fillValue(fillOf(id)); }
}

function finishRipples() {
  [...ripples.keys()].forEach(stopRipple);
}

// MARK: Strokes

function toArtPoint(event) {
  return [
    round2(inverse.a * event.clientX + inverse.c * event.clientY + inverse.e),
    round2(inverse.b * event.clientX + inverse.d * event.clientY + inverse.f)
  ];
}

// High-rate Pencil samples can place several stamps or fill several parts before
// one display frame. Keep all artwork, but avoid flooding the native sound/haptic
// bridge with feedback that immediately cuts itself off. Each new gesture responds now.
function drawingFeedback(gesture, name, paint) {
  const now = performance.now();
  if (gesture.feedbackAt !== undefined && now - gesture.feedbackAt < 60) { return; }
  gesture.feedbackAt = now;
  post({ kind: 'sound', name, paint });
}

function addPoint(event, isFinal = false) {
  const [x, y] = toArtPoint(event);
  const points = active.stroke.p;
  const lastX = points[points.length - 2];
  const lastY = points[points.length - 1];

  if (!active.moved && Math.hypot(x - points[0], y - points[1]) > TAP_SLOP_POINTS * unitsPerPoint) {
    active.moved = true;
  }
  // A stamp trail leaves a stamp every two stamp-widths, evenly spaced even when a fast
  // swipe jumps several widths between touch samples.
  if (active.stroke.s) {
    const spacing = active.stroke.w * STAMP_SCALE * 2.2;
    let fromX = lastX;
    let fromY = lastY;
    let distance = Math.hypot(x - fromX, y - fromY);
    let placed = false;
    while (distance >= spacing) {
      fromX = round2(fromX + (x - fromX) * spacing / distance);
      fromY = round2(fromY + (y - fromY) * spacing / distance);
      points.push(fromX, fromY);
      distance = Math.hypot(x - fromX, y - fromY);
      placed = true;
    }
    if (placed) { drawingFeedback(active, 'stamp'); }
    return;
  }
  const distance = Math.hypot(x - lastX, y - lastY);
  // Keep the real lift position even when it falls between the normal sample spacing.
  if (distance === 0 || (!isFinal && distance < MIN_STEP_POINTS * unitsPerPoint)) {
    // A stationary Pencil still changes force. Update the tip's width without adding
    // duplicate points, so small dots and slow detail work respond to pressure too.
    const factors = active.stroke.f;
    if (factors && factors.length) {
      const last = factors.length - 1;
      factors[last] = pressureFactor(event, factors[last]);
    }
    return;
  }
  points.push(x, y);
  const factors = active.stroke.f;
  if (factors) { factors.push(pressureFactor(event, factors[factors.length - 1])); }
}

function beginStroke(event) {
  // Rubbing an untouched page should not create invisible white artwork or an undo step.
  if (selectedTool === 'eraser' && !fills.size && !strokes.length) { return; }
  capture(event);
  const [x, y] = toArtPoint(event);
  const isStamp = selectedTool === 'stamp';
  const isEraser = selectedTool === 'eraser';
  const regionKey = isStamp ? undefined : regionKeyAt(event);
  if (!isStamp && !isEraser) { maskFor(regionKey); }
  active = {
    pointerId: event.pointerId,
    pointerType: event.pointerType,
    startTime: event.timeStamp,
    point: stagePoint(event),
    tool: selectedTool,
    regionKey,
    moved: false,
    predicted: [],
    stroke: {
      c: selectedTool === 'eraser' ? WHITE : selectedPaint,
      // Keep width precision: rounding art units is visible on a fine, zoomed-in line.
      w: brushSize * unitsPerPoint,
      // Brushes stay inside the starting region. Erasing can sweep across parts;
      // the separate outline layer always keeps the page's lines intact.
      r: isEraser ? undefined : regionKey,
      p: [x, y],
      q: nextOrder++
    }
  };
  if (isStamp) {
    delete active.stroke.r;
    active.stroke.s = selectedStamp;
    // Apple Pencil: a light tap makes a smaller stamp, a firm press a bigger one. A trail keeps
    // the size of its first press, so its spacing stays even.
    if (event.pointerType === 'pen') { active.stroke.w *= pressureFactor(event); }
    drawingFeedback(active, 'stamp');
  }
  if (selectedTool === 'brush' && BRUSHES.has(selectedBrush)) { active.stroke.b = selectedBrush; }
  if (active.stroke.b === 'magic') { active.stroke.h = Math.floor(Math.random() * 360); }
  if (active.stroke.b === 'spray') {
    active.stroke.d = Math.max(active.stroke.w * 0.07, unitsPerPoint * 0.8);
  }
  if (usesPressure(event, selectedTool, selectedBrush)) { active.stroke.f = [pressureFactor(event)]; }
  // Each mirrored copy keeps to the region where it lands; off screen, there is no copy.
  // Mirrored stamps aren't clipped, so they need no region.
  if (isStamp || selectedTool === 'brush') {
    const copies = [];
    mirrorFlips().forEach(flip => {
      if (isStamp) {
        copies.push({ stroke: { ...active.stroke, p: [] }, flip });
        return;
      }
      const mirrored = flipPoints([x, y], flip);
      const key = regionKeyAtArt(mirrored[0], mirrored[1]);
      if (key === null) { return; }
      maskFor(key);
      copies.push({ stroke: { ...active.stroke, r: key, p: [] }, flip });
    });
    if (copies.length) {
      active.mirrors = copies;
      showMirrorLine(true);
    }
  }
  requestLiveFrame();
  postHistory();
}

function cancelStroke() {
  active = null;
  clearLive();
  showMirrorLine(false);
  postHistory();
}

function finishStroke() {
  const { stroke, moved, tool, mirrors, regionKey } = active;
  active = null;
  clearLive();
  showMirrorLine(false);

  // An eraser tap clears the tapped region's fill; anything else becomes a dot or a stroke.
  const region = regions.get(regionKey ?? stroke.r);
  if (!moved && tool === 'eraser' && region && fillRegion(region, WHITE, [stroke.p[0], stroke.p[1]])) { return; }
  // Small brush marks are still marks. Only stamps are spaced into discrete dots.
  if (stroke.f) {
    stroke.f.length = stroke.p.length / 2;
    // A dot or an even press needs no factors at all.
    if (stroke.f.every(factor => factor === stroke.f[0])) {
      stroke.w *= stroke.f[0];
      delete stroke.f;
    }
  }

  if (tool === 'eraser') { stroke.e = nextOrder - 1; }

  // The ABC stamp's letters are used up once it lands.
  const stampBefore = stroke.s === 'letters' || stroke.s === 'numbers' ? stampPosition() : undefined;
  if (stroke.s === 'letters') {
    stroke.t = peekLetters(stroke.p.length / 2);
    stepLetters(stroke.p.length / 2);
  } else if (stroke.s === 'numbers') {
    stroke.n = peekNumbers(stroke.p.length / 2);
    stepNumbers(stroke.p.length / 2);
  }
  // Swift reads the letters or numbers aloud, for learning them while stamping.
  if (stroke.t || stroke.n) { post({ kind: 'say', text: stampTokens(stroke, stroke.p.length / 2).join(' ') }); }
  strokes.push(stroke);
  commitStroke(stroke);
  // A single stamp on a middle line would land on top of its own mirror image.
  const copies = (mirrors || []).filter(copy => {
    if (!stroke.s || stroke.p.length !== 2) { return true; }
    const point = flipPoints(stroke.p, copy.flip);
    return Math.hypot(point[0] - stroke.p[0], point[1] - stroke.p[1]) > stroke.w * STAMP_SCALE;
  }).map(copy => copy.stroke);
  (mirrors || []).forEach((copy, index) => {
    if (!copies.includes(copy.stroke)) { return; }
    copy.stroke.p = flipPoints(stroke.p, copy.flip);
    copy.stroke.w = stroke.w;
    if (stroke.f) { copy.stroke.f = stroke.f.slice(); } else { delete copy.stroke.f; }
    copy.stroke.q = nextOrder++;
    if (stroke.t) { copy.stroke.t = stroke.t; }
    if (stroke.n) { copy.stroke.n = stroke.n.slice(); }
    strokes.push(copy.stroke);
    commitStroke(copy.stroke);
  });
  record({ kind: 'stroke', stroke, mirrors: copies.length ? copies : undefined,
    stampBefore, stampAfter: stampBefore ? stampPosition() : undefined });
}

// MARK: Zoom

function isIdentity(z) {
  return sameZoom(z, IDENTITY);
}

function sameZoom(a, b) {
  return a.s === b.s && a.x === b.x && a.y === b.y;
}

function setViewBox(box) {
  svg.setAttribute('viewBox', box);
  if (outline) { outline.setAttribute('viewBox', box); }
}

function currentViewBox() {
  return isIdentity(zoom) ? baseViewBoxAttr : viewBoxFor(zoom);
}

// The page box grown to the stage's aspect, leaving at least PAGE_MARGIN_POINTS around the art.
function marginViewBox() {
  if (pageBox.length !== 4 || !(pageBox[2] > 0 && pageBox[3] > 0)) { return svg.getAttribute('viewBox'); }
  const k = Math.min(
    Math.max(1, stageWidth - PAGE_MARGIN_POINTS * 2) / pageBox[2],
    Math.max(1, stageHeight - PAGE_MARGIN_POINTS * 2) / pageBox[3]
  );
  const width = stageWidth / k;
  const height = stageHeight / k;
  return [pageBox[0] - (width - pageBox[2]) / 2, pageBox[1] - (height - pageBox[3]) / 2, width, height]
    .map(value => value.toFixed(4)).join(' ');
}

// The art under the viewport center and its current scale in screen points.
function resizeAnchor() {
  if (!view || isIdentity(target)) { return null; }
  const fit = baseFit();
  return {
    x: ((stageWidth / 2 - target.x) / target.s - fit.x) / fit.k,
    y: ((stageHeight / 2 - target.y) / target.s - fit.y) / fit.k,
    scale: fit.k * target.s
  };
}

function zoomForResize(anchor) {
  if (!anchor) { return IDENTITY; }
  const fit = baseFit();
  const s = Math.min(MAX_ZOOM, Math.max(1, anchor.scale / fit.k));
  return clampZoom({ s,
    x: stageWidth / 2 - (anchor.x * fit.k + fit.x) * s,
    y: stageHeight / 2 - (anchor.y * fit.k + fit.y) * s
  });
}

// Where the unzoomed page sits: stage = art * k + (x, y).
function baseFit() {
  const box = baseViewBoxAttr.split(' ').map(Number);
  const k = Math.min(stageWidth / box[2], stageHeight / box[3]);
  return {
    k,
    x: (stageWidth - box[2] * k) / 2 - box[0] * k,
    y: (stageHeight - box[3] * k) / 2 - box[1] * k,
    // Pan limits use the artwork, excluding the whole-page margins.
    width: pageBox[2] * k,
    height: pageBox[3] * k
  };
}

// The art rectangle that fills the stage at zoom z; it has the stage's aspect, so "meet" maps it exactly.
function viewBoxFor(z) {
  const fit = baseFit();
  const scale = z.s * fit.k;
  return [
    (-z.x / z.s - fit.x) / fit.k,
    (-z.y / z.s - fit.y) / fit.k,
    stageWidth / scale,
    stageHeight / scale
  ].map(value => value.toFixed(4)).join(' ');
}

// Keeps the page filling the stage along any axis where it is bigger than the stage, centered otherwise.
function clampZoom(z) {
  const s = Math.min(MAX_ZOOM, Math.max(1, z.s));
  const fit = baseFit();
  const axis = (offset, start, span, size) => {
    const scaled = span * s;
    if (scaled <= size) { return (size - scaled) / 2 - start * s; }
    return Math.min(-start * s, Math.max(size - (start + span) * s, offset));
  };
  const clamped = {
    s,
    x: axis(z.x, fit.x + pageBox[0] * fit.k, fit.width, stageWidth),
    y: axis(z.y, fit.y + pageBox[1] * fit.k, fit.height, stageHeight)
  };
  return s === 1 && Math.abs(clamped.x) < 0.01 && Math.abs(clamped.y) < 0.01 ? IDENTITY : clamped;
}

// Shows target on top of what is rendered for zoom, as a GPU transform while the gesture runs.
function applyVisual() {
  const s = target.s / zoom.s;
  const x = target.x - s * zoom.x;
  const y = target.y - s * zoom.y;
  const identity = Math.abs(s - 1) < 1e-6 && Math.abs(x) < 0.01 && Math.abs(y) < 0.01;
  layers.style.transform = identity ? '' : `translate(${x}px, ${y}px) scale(${s})`;
}

// Re-renders the layers crisply at target. The region map for the new view is built first,
// so the swap from the stretched preview to the sharp one happens in a single frame.
async function commitZoom() {
  stopZoomAnimation();
  const next = target.s < 1.02 ? IDENTITY : target;
  const token = ++zoomToken;
  if (sameZoom(next, zoom)) {
    target = zoom;
    zoomPending = false;
    applyVisual();
    await regionMapReady;
    drainDeferredInput();
    return;
  }
  target = next;
  zoomPending = true;
  const box = isIdentity(next) ? baseViewBoxAttr : viewBoxFor(next);
  regionMapReady = regionMapFor(box);
  const map = await regionMapReady;
  if (token !== zoomToken) { return; }
  zoomPending = false;

  zoom = next;
  mapToken += 1;
  setViewBox(box);
  updateMatrices();
  setRegionMap(map);
  applyVisual();
  postZoom();
  drainDeferredInput();
  if (previewStale && isIdentity(zoom)) { flushState(); }
}

function postZoom() {
  post({ kind: 'zoom', zoomed: !isIdentity(zoom) });
}

// Keyboard zoom (⌘+ and ⌘−): one step in or out around the middle of the page, animated like zoomOut.
function zoomStep(factor) {
  if (pinch || active || zoomPending || replaying || replayPreparing) { return; }
  const s = Math.min(MAX_ZOOM, Math.max(1, target.s * factor));
  if (s === target.s) { return; }
  const center = [stageWidth / 2, stageHeight / 2];
  const ratio = s / target.s;
  target = clampZoom({ s, x: center[0] - (center[0] - target.x) * ratio, y: center[1] - (center[1] - target.y) * ratio });
  animateZoom();
}

function zoomOut() {
  if (pinch || isIdentity(target)) { return; }
  target = IDENTITY;
  // No new strokes while the page animates back; they would land where it used to be.
  animateZoom();
}

function animateZoom() {
  stopZoomAnimation();
  zoomPending = true;
  layers.style.transition = 'transform 0.22s ease-out';
  applyVisual();
  zoomAnimationTimer = setTimeout(() => {
    zoomAnimationTimer = null;
    layers.style.transition = '';
    commitZoom();
  }, 240);
}

// Pencil contact and a new pinch take over from the visible animation frame,
// without waiting for its old deadline or jumping to its destination.
function stopZoomAnimation(keepVisible = false) {
  if (zoomAnimationTimer === null) { return; }
  clearTimeout(zoomAnimationTimer);
  zoomAnimationTimer = null;
  if (keepVisible) {
    const transform = getComputedStyle(layers).transform;
    const visual = new DOMMatrix(transform === 'none' ? undefined : transform);
    target = { s: zoom.s * visual.a,
      x: visual.e + visual.a * zoom.x, y: visual.f + visual.d * zoom.y };
  }
  layers.style.transition = '';
  applyVisual();
}

// Saving and leaving capture the whole page, not the zoomed-in part.
async function prepareForSnapshot(replayRequest = null) {
  hideHover();
  stopMissingBlinks();
  if (replayRequest === null) { endReplay(); }
  settleDrawing();
  cancelMagic();
  finishRipples();
  pinch = null;
  tap = null;
  layers.style.transition = '';
  target = IDENTITY;
  await commitZoom();
  // A cancelled replay must not finish a new Pencil mark that arrived while it waited.
  if (replayRequest !== null && replayRequest !== replayToken) { return; }
  // A buffered Pencil may have become an active stroke while the map was rebuilt.
  settleDrawing();
  await new Promise(resolve => requestAnimationFrame(() => resolve()));
}

function stagePoint(event) {
  return [event.clientX - stageLeft, event.clientY - stageTop];
}

// Two fingers zoom and pan; one finger left on the glass keeps panning.
// Two or more fingers might also be a finger tap; a one-finger pan never is.
function beginPinch(points) {
  stopZoomAnimation(true);
  layers.style.transition = '';
  pinch = { points: new Map(points), start: null, fingerTap: null };
  if (pinch.points.size > 1) {
    pinch.fingerTap = { time: performance.now(), fingers: pinch.points.size, zoom: target, origins: new Map(points) };
  }
  rebasePinch();
}

// Counts another finger on a possible finger tap, and drops the tap once any finger travels.
function trackFingerTap(pointerId, point, isNewFinger) {
  const fingerTap = pinch && pinch.fingerTap;
  if (!fingerTap) { return; }
  if (isNewFinger) {
    fingerTap.fingers = Math.max(fingerTap.fingers, pinch.points.size);
    fingerTap.origins.set(pointerId, point);
    return;
  }
  const origin = fingerTap.origins.get(pointerId);
  if (origin && Math.hypot(point[0] - origin[0], point[1] - origin[1]) > PAN_SLOP_POINTS) {
    pinch.fingerTap = null;
  }
}

// Called when the last finger lifts: a short, still touch puts the zoom back and asks Swift to undo or redo.
function finishFingerTap() {
  const fingerTap = pinch.fingerTap;
  if (!fingerTap || performance.now() - fingerTap.time > FINGER_TAP_MS) { return false; }
  target = fingerTap.zoom;
  applyVisual();
  post({ kind: 'gesture', name: fingerTap.fingers >= 3 ? 'redo' : 'undo' });
  return true;
}

function pinchSpan() {
  // Track every contact until lift, but a third finger must not move the pinch center.
  const points = [...pinch.points.values()].slice(0, 2);
  const center = [
    points.reduce((sum, point) => sum + point[0], 0) / points.length,
    points.reduce((sum, point) => sum + point[1], 0) / points.length
  ];
  const distance = points.length > 1 ? Math.hypot(points[0][0] - points[1][0], points[0][1] - points[1][1]) : 0;
  return { center, distance };
}

function rebasePinch() {
  const { center, distance } = pinchSpan();
  pinch.start = { zoom: target, center, distance };
}

function updatePinch() {
  const { center, distance } = pinchSpan();
  const start = pinch.start;
  const s = start.distance > 0 && distance > 0 ? start.zoom.s * distance / start.distance : start.zoom.s;
  // The page point under the fingers' starting center stays under their current center.
  const baseX = (start.center[0] - start.zoom.x) / start.zoom.s;
  const baseY = (start.center[1] - start.zoom.y) / start.zoom.s;
  const clampedScale = Math.min(MAX_ZOOM, Math.max(1, s));
  target = clampZoom({ s: clampedScale, x: center[0] - clampedScale * baseX, y: center[1] - clampedScale * baseY });
  applyVisual();
}

// MARK: History and persistence

function record(action) {
  undoStack.push(action);
  redoStack = [];
  changed();
}

function changed() {
  postHistory();
  isDirty = true;
  clearTimeout(saveTimer);
  saveTimer = setTimeout(flushState, 500);
}

// hasArt tells Swift whether there is anything worth saving to Photos.
// partsLeft and parts count the tappable parts still without a fill, and all of them,
// so Swift can offer to point out the last few.
function postHistory() {
  const savedArt = fills.size > 0 || strokes.length > 0;
  // Done must include the first Pencil mark waiting for a zoom map, just as Undo
  // does. An eraser on a blank page still has nothing to save or undo.
  const queuedMark = deferredInput.some(sample => sample.phase === 'down'
    && (savedArt || sample.settings.selectedTool !== 'eraser'));
  const pendingMark = active !== null || !!(tap && tap.filled && tap.filled.size) || queuedMark;
  const canUndo = undoStack.length > 0 || pendingMark;
  const canRedo = redoStack.length > 0 && !pendingMark;
  const hasArt = savedArt || pendingMark;
  const tappable = regions.size < 2 ? [] : tappableRegionKeys();
  const partsLeft = tappable.filter(key => !fills.has(key)).length;
  const key = `${canUndo}|${canRedo}|${hasArt}|${partsLeft}|${tappable.length}`;
  if (key === lastHistory) { return; }
  lastHistory = key;
  post({ kind: 'history', canUndo, canRedo, hasArt, partsLeft, parts: tappable.length });
}

// MARK: Magic colors

// Cheerful colors for magic fill, in an order where neighbors in the list never match.
const MAGIC_COLORS = ['#3D7AF5', '#FFD140', '#FF7DC2', '#40BF66', '#FF7333', '#9938F2', '#8EC9FF', '#F03D38', '#9BE3B0', '#FFAD47'];
let magicTimers = [];

// Color Together (SharePlay): fills made on another device, as { regionId: paint }.
// White clears a fill. Each is undoable here like a tap, but quiet: no ripple and no sound.
function remoteFills(map) {
  if (!map || typeof map !== 'object') { return 0; }
  let applied = 0;
  for (const [id, paint] of Object.entries(map)) {
    const region = regions.get(id);
    if (!region) { continue; }
    if (fillRegion(region, normalizePaint(paint), null)) { applied += 1; }
  }
  return applied;
}

// Every part still without a fill gets a color, popping in one after another from the
// top of the page down. It's one step in the history, so a single undo takes it all back.
function magicFill() {
  if (waitForDeferredInput(magicFill)) { return; }
  endReplay();
  settleDrawing();
  if (regions.size < 2) { return; }
  // Every part, specks included: the button only shows while a countable part is white,
  // and a tiny white star left behind would look like magic that missed.
  const missing = [...regions.keys()].filter(key => !fills.has(key));
  if (!missing.length) { return; }
  cancelMagic();

  const centers = new Map(missing.map(id => [id, regionCenter(regions.get(id)) || [0, 0]]));
  missing.sort((a, b) => centers.get(a)[1] - centers.get(b)[1] || centers.get(a)[0] - centers.get(b)[0]);
  const offset = Math.floor(Math.random() * MAGIC_COLORS.length);
  const changes = missing.map((id, index) => ({ id, previous: WHITE, next: MAGIC_COLORS[(index + offset) % MAGIC_COLORS.length] }));
  changes.forEach(change => {
    setFill(change.id, change.next);
    change.nextOrder = fillOrder.get(change.id);
  });
  refreshEraserMarks();
  record({ kind: 'batch', changes });

  // The colors are in place already (and saved); this only shows them arriving.
  const animate = !(reducedMotion && reducedMotion.matches);
  const gap = Math.min(70, 1400 / changes.length);
  changes.forEach((change, index) => {
    if (!animate) { return; }
    const region = regions.get(change.id);
    if (region) { region.style.fill = fillValue(WHITE); }
    magicTimers.push(setTimeout(() => {
      // Undone, or colored over by the artist before its turn: leave it as it is now.
      if (fillOf(change.id) !== change.next) {
        if (region) { region.style.fill = fillValue(fillOf(change.id)); }
        return;
      }
      startRipple(change.id, WHITE, change.next, centers.get(change.id));
      if (!ripples.has(change.id) && region) { region.style.fill = fillValue(change.next); }
      // A rising run of notes, but not one for every speck on a busy page.
      if (index % Math.max(1, Math.ceil(changes.length / 12)) === 0) {
        post({ kind: 'sound', name: 'fill', paint: change.next });
      }
    }, index * gap));
  });
  if (animate) {
    // Done once the last ripple has spread; saving waits until then, so the preview isn't half white.
    magicTimers.push(setTimeout(() => { magicTimers = []; }, changes.length * gap + RIPPLE_MS + 50));
  } else {
    post({ kind: 'sound', name: 'fill', paint: changes[0].next });
  }
  announceIfComplete();
}

// Stops a magic fill still popping in, showing every part with its real color.
function cancelMagic() {
  if (!magicTimers.length) { return; }
  magicTimers.forEach(clearTimeout);
  magicTimers = [];
  regions.forEach((region, id) => {
    if (!ripples.has(id)) { region.style.fill = fillValue(fillOf(id)); }
  });
}

// MARK: Color by number

// The palette's first eight colors, in its order: Blue, Pink, Purple, Yellow, Green, Orange, Red, Brown.
const NUMBER_COLORS = ['#3D7AF5', '#FF7DC2', '#9938F2', '#FFD140', '#40BF66', '#FF7333', '#F03D38', '#8C5429'];
let numbersOn = false;
let numberLayer = null;
let numberSpots = null;
const numberLabels = new Map();

function setNumbers(on) {
  on = on === true;
  if (on === numbersOn) { return; }
  numbersOn = on;
  if (on) {
    buildNumbers();
  } else {
    removeNumbers();
  }
}

// Each part's number comes from its place in the page, so it is the same on every visit.
async function buildNumbers() {
  if (regions.size < 2) { return; }
  if (!numberSpots) { numberSpots = await findNumberSpots(); }
  if (!numbersOn || !numberSpots || !outline) { return; }
  removeNumbers();
  numberLayer = document.createElementNS(SVG_NS, 'g');
  numberLayer.setAttribute('pointer-events', 'none');
  const span = Math.max(pageBox[2] || 400, pageBox[3] || 400);
  const keys = tappableRegionKeys();
  keys.forEach((id, index) => {
    const spot = numberSpots.get(id);
    if (!spot) { return; }
    // Room for the digit: a little under the distance to the part's nearest edge.
    const size = Math.min(span / 14, spot.room * 1.25);
    if (size < span / 70) { return; }
    const color = NUMBER_COLORS[(index * 3) % NUMBER_COLORS.length];
    const text = document.createElementNS(SVG_NS, 'text');
    text.setAttribute('x', spot.x);
    text.setAttribute('y', spot.y);
    text.setAttribute('text-anchor', 'middle');
    text.setAttribute('dominant-baseline', 'central');
    text.style.font = `800 ${size}px ui-rounded, -apple-system, sans-serif`;
    text.style.fill = '#2B2B2B';
    text.style.stroke = '#FFFFFF';
    text.style.strokeWidth = `${size * 0.16}px`;
    text.style.paintOrder = 'stroke';
    text.textContent = String(NUMBER_COLORS.indexOf(color) + 1);
    numberLayer.appendChild(text);
    numberLabels.set(id, { text, color });
  });
  numberLayer.setAttribute('data-snapshot-guide', '');
  outline.appendChild(numberLayer);
  numberLabels.forEach((_, id) => refreshNumber(id));
}

// A number goes away once its part has the right color, with any effect on it.
function refreshNumber(id) {
  const label = numberLabels.get(id);
  if (!label) { return; }
  const fill = fills.get(id);
  label.text.style.display = fill && paintParts(fill).color === label.color ? 'none' : '';
}

function removeNumbers() {
  if (numberLayer) { numberLayer.remove(); }
  numberLayer = null;
  numberLabels.clear();
}

// Guides created during a capture stay hidden too. Preview and Photos captures can
// overlap, so restore them only after the last capture finishes.
let snapshotHides = 0;
function setSnapshotGuidesHidden(hidden) {
  snapshotHides = Math.max(0, snapshotHides + (hidden ? 1 : -1));
  document.body.classList.toggle('snapshotting', snapshotHides > 0);
}

// For each part, the visible point farthest from its edges (and how far that is), in art units.
// The page is drawn small with a flat color per part, then a distance transform finds the roomiest spot.
async function findNumberSpots() {
  if (pageBox.length !== 4 || !(pageBox[2] > 0) || !(pageBox[3] > 0)) { return null; }
  const width = 240;
  const height = Math.max(1, Math.round(width * pageBox[3] / pageBox[2]));
  try {
    const clone = svg.cloneNode(true);
    clone.removeAttribute('id');
    clone.removeAttribute('style');
    clone.setAttribute('viewBox', pageBox.join(' '));
    clone.setAttribute('preserveAspectRatio', 'none');
    clone.setAttribute('width', width);
    clone.setAttribute('height', height);
    clone.querySelectorAll('style').forEach(element => element.remove());
    const keys = [null];
    const sources = svg.querySelectorAll('*');
    clone.querySelectorAll('*').forEach((element, index) => {
      const owner = element.closest('[data-region]');
      if (owner === element) {
        keys.push(element.getAttribute('data-region'));
        const key = keys.length - 1;
        element.setAttribute('style', `fill:rgb(${(key % 20) * 12},${Math.floor(key / 20) * 12},0);stroke:none`);
        element.setAttribute('shape-rendering', 'crispEdges');
      } else if (owner) {
        element.setAttribute('style', 'fill:inherit;stroke:none');
      } else if (SHAPES.has(element.tagName.toLowerCase())) {
        // The line art, in pure black (no part), so a number never sits on a line inside its part.
        const source = sources[index];
        const style = source ? getComputedStyle(source) : null;
        const fill = style && style.fill !== 'none' && normalizeColor(style.fill) !== WHITE ? 'rgb(0,0,0)' : 'none';
        const stroke = style && style.stroke !== 'none' ? 'rgb(0,0,0)' : 'none';
        element.setAttribute('style', `fill:${fill};stroke:${stroke}`);
      }
    });
    const image = new Image();
    image.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(clone));
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, 0, 0, width, height);
    const pixels = new Uint32Array(context.getImageData(0, 0, width, height).data.buffer);
    const ids = new Int16Array(width * height);
    for (let i = 0; i < ids.length; i += 1) {
      const pixel = pixels[i];
      ids[i] = (pixel >>> 24) >= 128 ? Math.round((pixel & 255) / 12) + Math.round(((pixel >>> 8) & 255) / 12) * 20 : 0;
    }
    // Chamfer distance to the nearest pixel of another part (or the page edge).
    const far = 1e9;
    const distance = new Float32Array(width * height);
    for (let y = 0, i = 0; y < height; y += 1) {
      for (let x = 0; x < width; x += 1, i += 1) {
        const id = ids[i];
        const edge = x === 0 || y === 0 || x === width - 1 || y === height - 1
          || ids[i - 1] !== id || ids[i + 1] !== id || ids[i - width] !== id || ids[i + width] !== id;
        distance[i] = edge ? 1 : far;
      }
    }
    const pass = (from, to, step) => {
      for (let y = from; y !== to; y += step) {
        for (let x = step > 0 ? 0 : width - 1; step > 0 ? x < width : x >= 0; x += step) {
          const i = y * width + x;
          const id = ids[i];
          let best = distance[i];
          const look = (dx, dy, cost) => {
            const nx = x + dx;
            const ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= width || ny >= height) { return; }
            const j = ny * width + nx;
            if (ids[j] === id && distance[j] + cost < best) { best = distance[j] + cost; }
          };
          look(-step, 0, 1); look(0, -step, 1); look(-step, -step, 1.414); look(step, -step, 1.414);
          distance[i] = best;
        }
      }
    };
    pass(0, height, 1);
    pass(height - 1, -1, -1);
    const best = new Map();
    for (let i = 0; i < ids.length; i += 1) {
      const key = keys[ids[i]];
      if (!key) { continue; }
      const current = best.get(key);
      if (!current || distance[i] > current.d) { best.set(key, { d: distance[i], i }); }
    }
    const unit = pageBox[2] / width;
    const spots = new Map();
    best.forEach(({ d, i }, key) => {
      spots.set(key, {
        x: pageBox[0] + ((i % width) + 0.5) * unit,
        y: pageBox[1] + (Math.floor(i / width) + 0.5) * unit,
        room: d * unit
      });
    });
    return spots;
  } catch {
    return null;
  }
}

// MARK: Line color

// The outlines can be recolored (brown, navy, purple, pink); black puts each page's own lines back.
// Saved with the drawing as "lines", once there is something drawn.
const DEFAULT_LINES = '#111111';
let lineColor = DEFAULT_LINES;

function setLineColor(color, remember) {
  if (remember) {
    if (waitForDeferredInput(() => setLineColor(color, true))) { return; }
    endReplay();
    settleDrawing();
  }
  const next = color === 'rainbow' ? 'rainbow' : normalizeColor(color || DEFAULT_LINES);
  if (next === lineColor || !outline) { return; }
  const previous = lineColor;
  lineColor = next;
  applyLineColor();
  // Bold edges on traced clip art take the new line color too.
  if (boldLines) {
    boldLines = false;
    setBoldLines(true);
  }
  if (remember) { record({ kind: 'lines', previous, next }); }
  post({ kind: 'lines', color: lineColor });
}

// Rainbow lines: one gradient across the whole page, so every outline shades through the same colors.
function lineRainbowPaint() {
  const id = 'line-rainbow';
  if (!outline.querySelector(`#${id}`)) {
    const gradient = document.createElementNS(SVG_NS, 'linearGradient');
    gradient.id = id;
    gradient.setAttribute('gradientUnits', 'userSpaceOnUse');
    const box = pageBox.length === 4 ? pageBox : [0, 0, 400, 400];
    gradient.setAttribute('x1', box[0]);
    gradient.setAttribute('y1', box[1]);
    gradient.setAttribute('x2', box[0] + box[2]);
    gradient.setAttribute('y2', box[1] + box[3]);
    RAINBOW.forEach((color, index) => {
      const stop = document.createElementNS(SVG_NS, 'stop');
      stop.setAttribute('offset', `${index / (RAINBOW.length - 1)}`);
      stop.setAttribute('stop-color', color);
      gradient.appendChild(stop);
    });
    const defs = document.createElementNS(SVG_NS, 'defs');
    defs.appendChild(gradient);
    outline.insertBefore(defs, outline.firstChild);
  }
  return `url(#${id})`;
}

function applyLineColor() {
  if (!outline) { return; }
  const isDefault = lineColor === DEFAULT_LINES;
  const paint = lineColor === 'rainbow' ? lineRainbowPaint() : lineColor;
  outline.querySelectorAll('*').forEach(element => {
    if (!SHAPES.has(element.tagName.toLowerCase()) || (numberLayer && numberLayer.contains(element))) { return; }
    const style = getComputedStyle(element);
    // Remember the page's own colors the first time, so black can bring them back exactly.
    if (element.dataset.lineStroke === undefined) { element.dataset.lineStroke = element.style.stroke || ''; }
    if (element.dataset.lineFill === undefined) { element.dataset.lineFill = element.style.fill || ''; }
    if (isDefault) {
      element.style.stroke = element.dataset.lineStroke;
      element.style.fill = element.dataset.lineFill;
      return;
    }
    if (element.closest('defs')) { return; }
    if (style.stroke && style.stroke !== 'none') { element.style.stroke = paint; }
    // Dark filled shapes in the line art (eyes, noses) follow the lines; white ones stay white.
    if (style.fill && style.fill !== 'none' && normalizeColor(style.fill) !== WHITE) { element.style.fill = paint; }
  });
}

// MARK: Bold lines

// A grown-ups setting: every outline about 60% thicker, easier to see and to color inside.
let boldLines = false

function setBoldLines(on) {
  on = on === true;
  if (on === boldLines || !outline) { return; }
  boldLines = on;
  // Pages traced from clip art draw their lines as filled black shapes, not strokes; those get an
  // edge in their own color instead, which thickens them the same way.
  const span = pageBox.length === 4 ? Math.max(pageBox[2], pageBox[3]) : 600;
  outline.querySelectorAll('*').forEach(element => {
    if (!SHAPES.has(element.tagName.toLowerCase()) || element.closest('defs')) { return; }
    if (numberLayer && numberLayer.contains(element)) { return; }
    const style = getComputedStyle(element);
    if (element.dataset.lineWidth === undefined) {
      element.dataset.lineWidth = element.style.strokeWidth || '';
      element.dataset.lineEdge = element.style.stroke || '';
      element.dataset.lineJoin = element.style.strokeLinejoin || '';
      const stroked = style.stroke && style.stroke !== 'none';
      element.dataset.baseWidth = String(stroked ? (parseFloat(style.strokeWidth) || 0) : 0);
      const filled = style.fill && style.fill !== 'none' && normalizeColor(style.fill) !== WHITE;
      element.dataset.filledLine = !stroked && filled ? '1' : '';
    }
    const base = Number(element.dataset.baseWidth);
    if (base > 0) {
      element.style.strokeWidth = on ? `${base * 1.6}px` : element.dataset.lineWidth;
    } else if (element.dataset.filledLine) {
      element.style.stroke = on ? style.fill : element.dataset.lineEdge;
      element.style.strokeWidth = on ? `${span * 0.011}px` : element.dataset.lineWidth;
      element.style.strokeLinejoin = on ? 'round' : element.dataset.lineJoin;
    }
  });
}

// "What's left?": the parts with no fill yet blink a few times. Zoomed in, the page
// zooms out first so none of them are off screen.
let missingBlinks = [];
let missingBlinkTimer = null;

function stopMissingBlinks(key) {
  if (key === undefined) {
    clearTimeout(missingBlinkTimer);
    missingBlinkTimer = null;
  }
  missingBlinks = missingBlinks.filter(element => {
    if (key !== undefined && element.dataset.missingRegion !== key) { return true; }
    element.getAnimations().forEach(animation => animation.cancel());
    element.remove();
    return false;
  });
}

function showMissing() {
  if (regions.size < 2 || replaying || replayPreparing) { return; }
  const missing = tappableRegionKeys().filter(key => !fills.has(key));
  if (!missing.length) { return; }
  const zoomed = !isIdentity(target);
  stopMissingBlinks();
  zoomOut();
  missingBlinkTimer = setTimeout(() => {
    missingBlinkTimer = null;
    blinkRegions(missing);
  }, zoomed ? 260 : 0);
}

function blinkRegions(keys) {
  stopMissingBlinks();
  missingBlinks = keys.filter(key => regions.has(key) && !fills.has(key)).map(key => {
    const region = regions.get(key);
    // A deep copy, like the fill hover tint, so a region made of several shapes blinks whole.
    const blink = region.cloneNode(true);
    blink.setAttribute('data-snapshot-guide', '');
    blink.dataset.missingRegion = key;
    [blink, ...blink.querySelectorAll('*')].forEach(element => {
      element.removeAttribute('id');
      element.removeAttribute('data-region');
      if (element.style) {
        element.style.fill = '#FFB020';
        element.style.stroke = 'none';
      }
    });
    blink.style.pointerEvents = 'none';
    blink.style.opacity = '0';
    region.after(blink);
    return blink;
  });
  missingBlinks.forEach(blink => {
    if (!blink.animate) { return; }
    const animation = blink.animate(
      [{ opacity: 0 }, { opacity: 0.85 }, { opacity: 0 }],
      { duration: 600, iterations: 3, easing: 'ease-in-out' }
    );
    animation.onfinish = () => {
      blink.remove();
      missingBlinks = missingBlinks.filter(element => element !== blink);
    };
  });
  post({ kind: 'sound', name: 'stamp' });
}

function serializeArtworkState() {
  const state = { fills: Object.fromEntries(fills), strokes };
  // The name is geometry, so it belongs to this drawing rather than the current setting.
  if (CANVAS_CONFIG.name !== null && (fills.size || strokes.length)) { state.name = CANVAS_CONFIG.name; }
  // A scanned drawing's page lives apart from the drawing; the state always says which scan it is.
  if (CANVAS_CONFIG.scan) { state.scan = CANVAS_CONFIG.scan; }
  // Only written when there are fills, so a blank page still matches the empty state Swift looks for.
  if (fillOrder.size) { state.order = Object.fromEntries(fillOrder); }
  if (strokes.some(stroke => stroke.s === 'letters' || stroke.s === 'numbers')) { state.stamps = stampPosition(); }
  if (lineColor !== DEFAULT_LINES && (fills.size || strokes.length)) { state.lines = lineColor; }
  return JSON.stringify(state);
}

// A native thumbnail request can arrive after the next Pencil contact. Recheck
// before capture so automatic previews yield to drawing and retry when idle.
function previewCanCapture() {
  if (!active && !tap && !pinch && !zoomPending && !mapPending && !deferredInput.length
      && !replaying && !replayPreparing && !magicTimers.length && isIdentity(zoom) && isIdentity(target)) { return true; }
  previewStale = true;
  clearTimeout(saveTimer);
  saveTimer = setTimeout(flushState, 500);
  return false;
}

// Serializing and persisting the whole drawing is deferred until the canvas is idle.
function flushState() {
  clearTimeout(saveTimer);
  saveTimer = null;
  // A replay or a magic fill still popping in shows a half-finished picture; previews wait until it's over.
  if (active || replaying || magicTimers.length) {
    saveTimer = setTimeout(flushState, 500);
    return;
  }
  // A zoomed-in screen would make a cropped thumbnail; it is taken once the whole page shows again.
  const showsWholePage = isIdentity(zoom) && isIdentity(target);
  if (!isDirty && !(previewStale && showsWholePage)) { return; }
  isDirty = false;
  previewStale = !showsWholePage;
  // A hover tint must never end up in a thumbnail.
  hideHover();
  post({ kind: 'state', value: serializeArtworkState(), art: showsWholePage ? artRect() : null, preview: showsWholePage });
}

// Where the page's artwork sits in the web view, so Swift can crop previews to it.
function artRect() {
  const matrix = svg.getScreenCTM();
  if (pageBox.length !== 4 || !(pageBox[2] > 0) || !matrix) { return null; }
  return [matrix.a * pageBox[0] + matrix.e, matrix.d * pageBox[1] + matrix.f, matrix.a * pageBox[2], matrix.d * pageBox[3]];
}

function parseStroke(item) {
  if (item && typeof item === 'object' && Array.isArray(item.p) && item.p.length >= 2) {
    const points = item.p.map(Number);
    if (points.length % 2) { points.pop(); }
    if (!points.every(Number.isFinite)) { return null; }
    const width = Number(item.w);
    const stroke = { c: normalizePaint(item.c), w: Number.isFinite(width) && width > 0 ? width : 22, p: points };
    if (typeof item.r === 'string') { stroke.r = item.r; }
    if (typeof item.s === 'string' && STAMP_PATHS.has(item.s)) { stroke.s = item.s; }
    if (stroke.s === 'letters' && typeof item.t === 'string') { stroke.t = lettersIn(item.t).slice(0, 400).join(''); }
    if (stroke.s === 'numbers' && Array.isArray(item.n)) {
      stroke.n = item.n.slice(0, 400).map(value => Math.min(10, Math.max(1, Math.round(Number(value)) || 1)));
    }
    if (Number.isFinite(item.q)) { stroke.q = item.q; }
    if (BRUSHES.has(item.b)) { stroke.b = item.b; }
    if (Number.isFinite(item.e) && isEraserMark(stroke)) { stroke.e = item.e; }
    if (stroke.b === 'spray' && Number.isFinite(item.d) && item.d > 0) {
      stroke.d = Math.min(stroke.w * 0.4, Math.max(stroke.w * 0.07, item.d));
    }
    if (Number.isFinite(item.h)) { stroke.h = Math.round(item.h) % 360; }
    if (Array.isArray(item.f) && item.f.length === points.length / 2) {
      stroke.f = item.f.map(factor => Math.min(2, Math.max(0.3, Number(factor) || 1)));
    }
    return stroke;
  }
  if (typeof item !== 'string') { return null; }

  // Earlier versions saved each stroke as SVG polyline markup.
  legacyHolder.innerHTML = item;
  const polyline = legacyHolder.firstElementChild;
  const points = [];
  if (polyline && polyline.points) {
    for (let i = 0; i < polyline.points.numberOfItems; i += 1) {
      const point = polyline.points.getItem(i);
      points.push(round(point.x), round(point.y));
    }
  }
  const stroke = polyline && points.length ? {
    c: normalizeColor(polyline.getAttribute('stroke')),
    w: parseFloat(polyline.getAttribute('stroke-width')) || 22,
    p: points
  } : null;
  legacyHolder.textContent = '';
  return stroke;
}

function importArtworkState(rawState) {
  if (!rawState) { return; }

  let state = null;
  try {
    state = JSON.parse(rawState);
  } catch {
    return;
  }
  if (!state || typeof state !== 'object' || Array.isArray(state) ||
      !state.fills || typeof state.fills !== 'object' || Array.isArray(state.fills) ||
      !Array.isArray(state.strokes)) { return; }

  resetArtwork();
  setLineColor(typeof state.lines === 'string' ? state.lines : DEFAULT_LINES, false);
  Object.entries(state.fills || {}).forEach(([id, fill]) => setFill(id, normalizePaint(fill)));
  strokes = (state.strokes || []).map(parseStroke).filter(Boolean);
  restoreStampPosition(state.stamps);
  // Older drawings already store the numbers printed on the last number trail.
  if (!state.stamps) {
    const lastNumbers = [...strokes].reverse().find(stroke => stroke.s === 'numbers' && stroke.n && stroke.n.length);
    if (lastNumbers) { countIndex = lastNumbers.n[lastNumbers.n.length - 1] % 10; }
  }
  // Drawings from before the order was saved replay their fills first.
  const savedOrder = state.order && typeof state.order === 'object' ? state.order : null;
  fills.forEach((_, id) => {
    const value = savedOrder ? Number(savedOrder[id]) : 0;
    fillOrder.set(id, Number.isFinite(value) ? value : 0);
  });
  let highest = 0;
  fillOrder.forEach(value => { highest = Math.max(highest, value); });
  strokes.forEach(stroke => { highest = Math.max(highest, stroke.q || 0, stroke.e || 0); });
  // Eraser marks from before they could be covered: only fills made from now on do, so the picture
  // opens looking as it was left.
  strokes.forEach(stroke => { if (stroke.e === undefined && isEraserMark(stroke)) { stroke.e = highest; } });
  nextOrder = highest + 1;
  redrawPaint();
  postHistory();
}

// MARK: Replay

// "Watch it again": redraws the picture in the order it was colored, then puts it back exactly.
// Only the screen changes; the drawing itself (fills, strokes, history) is never touched.
let replayToken = 0;
let replaying = false;
let replayPreparing = false;
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
const nextFrame = () => new Promise(resolve => requestAnimationFrame(() => resolve()));

async function replay() {
  if (replaying || replayPreparing || (!fills.size && !strokes.length && !active && !deferredInput.length)) { return; }
  const token = ++replayToken;
  replayPreparing = true;
  post({ kind: 'replay', playing: true });
  await prepareForSnapshot(token);
  if (token !== replayToken) { return; }
  if (!fills.size && !strokes.length) { endReplay(); return; }
  replayPreparing = false;
  flushState();
  replaying = true;

  const events = [];
  fills.forEach((value, id) => events.push({ order: fillOrder.get(id) || 0, index: -1, id, value }));
  strokes.forEach((stroke, index) => events.push({ order: stroke.q || 0, index, stroke }));
  events.sort((a, b) => a.order - b.order || a.index - b.index);

  replayStrokes = [];
  replayFills = new Set();
  regions.forEach(region => { region.style.fill = WHITE; });
  clearRect(paint);
  // About five seconds in all, however much was colored.
  const pause = Math.max(30, Math.min(220, 5000 / events.length));
  await wait(350);

  for (const event of events) {
    if (token !== replayToken) { return; }
    if (event.stroke) {
      await drawReplayStroke(event.stroke, token);
      if (token !== replayToken) { return; }
      replayStrokes.push(event.stroke);
    } else {
      const region = regions.get(event.id);
      if (region) {
        region.style.fill = fillValue(event.value);
        replayFills.add(event.id);
        refreshEraserMarks();
        const origin = regionCenter(region);
        if (origin) { startRipple(event.id, WHITE, event.value, origin); }
        // The replay plays the picture's own tune back.
        post({ kind: 'sound', name: 'fill', paint: event.value });
      }
    }
    await wait(pause);
  }
  if (token === replayToken) { endReplay(); }
}

// Long strokes appear over a few frames, as if being drawn again.
async function drawReplayStroke(stroke, token) {
  const pointCount = stroke.p.length / 2;
  // A stamp trail comes back one stamp at a time; long strokes appear over a few frames.
  const steps = stroke.s ? Math.min(pointCount, 12) : (pointCount < 3 ? 1 : Math.min(10, Math.ceil(pointCount / 12)));
  for (let step = 1; step <= steps; step += 1) {
    if (token !== replayToken) { return; }
    const count = Math.max(1, Math.round(pointCount * step / steps)) * 2;
    clearLive();
    if (step === steps) {
      // Commit once. Repainting every partial path makes translucent brushes darker.
      commitStroke(stroke);
    } else {
      liveRect = drawToLive(stroke, stroke.p.slice(0, count));
      await nextFrame();
    }
  }
}

function regionCenter(region) {
  try {
    const box = region.getBBox();
    return box.width && box.height ? [box.x + box.width / 2, box.y + box.height / 2] : null;
  } catch {
    return null;
  }
}

// Ends a replay early or on time and shows the finished picture again.
function endReplay() {
  replayToken += 1;
  if (!replaying && !replayPreparing) { return; }
  const wasPlaying = replaying;
  replayPreparing = false;
  replaying = false;
  replayStrokes = null;
  replayFills = null;
  // Preparation has not cleared the painting yet; preserve any newer live stroke.
  if (wasPlaying) {
    clearLive();
    finishRipples();
    regions.forEach((region, id) => { region.style.fill = fillValue(fillOf(id)); });
    redrawPaint();
  }
  post({ kind: 'replay', playing: false });
}

// MARK: Commands from Swift

function setInputMode(mode) {
  if (mode === inputMode) { return; }
  const previousMode = inputMode;
  inputMode = mode;
  hideHover();
  if (mode === 'draw') {
    // Keep dismissal contacts ignored until lift, including a second finger joining
    // that gesture. A covered/inactive screen can lose lift events, so resume afresh.
    if (previousMode === 'blocked') { ignoredPointers.clear(); }
  } else {
    if (pinch) {
      pinch = null;
      commitZoom();
    }
    requestArtworkFlush();
  }
}

function setState(paintValue, tool, size, stamp, brush, onlyPencil, mirror) {
  pencilOnly = onlyPencil === true;
  mirrorMode = ['two', 'four', 'six'].includes(mirror) ? mirror : (mirror === true ? 'two' : 'off');
  selectedPaint = normalizePaint(paintValue);
  selectedTool = tool;
  brushSize = size;
  selectedStamp = STAMP_PATHS.has(stamp) ? stamp : 'star';
  selectedBrush = BRUSHES.has(brush) ? brush : 'marker';
  // The ring or tint shows the old tool or paint; the next hover move draws the new one.
  hideHover();
}

function undo() {
  if (waitForDeferredInput(undo)) { return; }
  endReplay();
  // Undo the mark being made, rather than dropping it and also undoing the previous mark.
  settleDrawing();
  const action = undoStack.pop();
  if (!action) { return; }
  cancelMagic();

  if (action.kind === 'fill') {
    restoreFill(action.id, action.previous, action.previousOrder);
  } else if (action.kind === 'lines') {
    setLineColor(action.previous, false);
  } else if (action.kind === 'batch') {
    action.changes.forEach(change => restoreFill(change.id, change.previous, change.previousOrder));
  } else if (action.kind === 'reset') {
    action.fills.forEach((color, id) => setFill(id, color));
    strokes = action.strokes.slice();
    fillOrder.clear();
    action.order.forEach((order, id) => fillOrder.set(id, order));
    nextOrder = action.nextOrder;
    restoreStampPosition(action.stamps);
    redrawPaint();
  } else {
    // A stroke and its mirrored copies go in one step.
    const removed = [...(action.mirrors || []), action.stroke];
    // Undoing letters gives them back, so the next stamp is the same letter again.
    if (action.stampBefore) { restoreStampPosition(action.stampBefore); }
    else {
      if (action.stroke.t) { stepLetters(-lettersIn(action.stroke.t).length); }
      if (action.stroke.n) { stepNumbers(-action.stroke.n.length); }
    }
    removed.forEach(stroke => {
      const index = strokes.lastIndexOf(stroke);
      if (index >= 0) { strokes.splice(index, 1); }
    });
    // An unclipped mark needs one full redraw. Otherwise redraw each affected region once,
    // even when several kaleidoscope copies landed in the same region.
    if (removed.some(stroke => typeof stroke.r !== 'string') || strokes.some(stroke => typeof stroke.r !== 'string')) {
      // Unclipped stamps and eraser marks can overlap several regions. Replaying them
      // inside a single region changes their edge compositing and can alter the picture.
      redrawPaint();
    } else {
      new Set(removed.map(stroke => stroke.r)).forEach(redrawRegion);
    }
  }

  refreshEraserMarks();
  redoStack.push(action);
  changed();
}

function redo() {
  if (waitForDeferredInput(redo)) { return; }
  endReplay();
  settleDrawing();
  const action = redoStack.pop();
  if (!action) { return; }
  cancelMagic();

  if (action.kind === 'fill') {
    restoreFill(action.id, action.next, action.nextOrder);
  } else if (action.kind === 'lines') {
    setLineColor(action.next, false);
  } else if (action.kind === 'batch') {
    action.changes.forEach(change => restoreFill(change.id, change.next, change.nextOrder));
  } else if (action.kind === 'reset') {
    clearArtwork();
  } else {
    if (action.stampAfter) { restoreStampPosition(action.stampAfter); }
    else {
      if (action.stroke.t) { stepLetters(lettersIn(action.stroke.t).length); }
      if (action.stroke.n) { stepNumbers(action.stroke.n.length); }
    }
    strokes.push(action.stroke);
    commitStroke(action.stroke);
    (action.mirrors || []).forEach(copy => {
      strokes.push(copy);
      commitStroke(copy);
    });
  }

  refreshEraserMarks();
  undoStack.push(action);
  changed();
}

function clearArtwork() {
  cancelMagic();
  stopMissingBlinks();
  finishRipples();
  regions.forEach((region, id) => setFill(id, WHITE));
  strokes = [];
  restoreStampPosition(null);
  nextOrder = 1;
  redrawPaint();
}

// Clears the drawing and history, used before loading a saved state.
function resetArtwork() {
  cancelStroke();
  clearArtwork();
  undoStack = [];
  redoStack = [];
  postHistory();
}

// The artist's "start over": clears the picture as one undoable step.
function startOver() {
  if (waitForDeferredInput(startOver)) { return; }
  endReplay();
  settleDrawing();
  if (!fills.size && !strokes.length) { return; }
  const action = { kind: 'reset', fills: new Map(fills), strokes: strokes.slice(),
    order: new Map(fillOrder), nextOrder, stamps: stampPosition() };
  clearArtwork();
  record(action);
  flushState();
}

// MARK: Hover

// A hovering Pencil or pointer shows where, and how wide, the brush or eraser will paint.
// With the bucket, it tints the part of the picture a tap would fill.
function showHover(event) {
  if (active || pinch || tap || replaying || replayPreparing || zoomPending) {
    hideHover();
    return;
  }
  if (selectedTool === 'bucket') {
    hoverRing.style.opacity = '0';
    showFillHover(event);
    return;
  }
  hideFillHover();
  const [x, y] = stagePoint(event);
  const isStamp = selectedTool === 'stamp';
  // A stamp's outline reaches a little past its radius, so its preview box gets some room.
  const size = Math.max(6, isStamp ? brushSize * STAMP_SCALE * STAMP_REACH * 2 : brushSize);
  hoverRing.style.width = `${size}px`;
  hoverRing.style.height = `${size}px`;
  hoverRing.style.transform = `translate(${x - size / 2}px, ${y - size / 2}px)`;
  hoverRing.classList.toggle('stamp', isStamp);
  if (isStamp) {
    drawStampPreview(size);
    hoverRing.style.backgroundColor = 'transparent';
  } else {
    hoverRing.style.backgroundColor = selectedTool === 'eraser' ? 'rgba(255, 255, 255, 0.6)' : `${paintParts(selectedPaint).color}55`;
  }
  hoverRing.style.opacity = '1';
}

// A see-through copy of the stamp a tap would place, in its paint, size and shape.
let stampPreview = null;
let stampPreviewKey = '';

function drawStampPreview(size) {
  if (!stampPreview) {
    stampPreview = document.createElement('canvas');
    hoverRing.appendChild(stampPreview);
  }
  const scale = window.devicePixelRatio || 1;
  const key = `${selectedStamp}|${selectedPaint}|${size}|${scale}|${selectedStamp === 'letters' ? peekLetters(1) : (selectedStamp === 'numbers' ? peekNumbers(1)[0] : '')}`;
  if (key === stampPreviewKey) { return; }
  stampPreviewKey = key;
  stampPreview.width = Math.ceil(size * scale);
  stampPreview.height = Math.ceil(size * scale);
  const context = stampPreview.getContext('2d');
  context.setTransform(scale, 0, 0, scale, 0, 0);
  context.clearRect(0, 0, size, size);
  context.globalAlpha = 0.6;
  context.lineJoin = 'round';
  const radius = brushSize * STAMP_SCALE;
  const path = new Path2D();
  path.addPath(STAMP_PATHS.get(selectedStamp) || STAMP_PATHS.get('star'), new DOMMatrix().translate(size / 2, size / 2).scale(radius));
  context.fillStyle = canvasPreviewPaint(selectedPaint, size);
  if (selectedStamp === 'letters' || selectedStamp === 'numbers') {
    drawLetters(context, { s: selectedStamp, t: peekLetters(1), n: peekNumbers(1) }, [size / 2, size / 2], radius);
    return;
  }
  context.fill(path);
  context.lineWidth = radius * 0.12;
  context.strokeStyle = '#2B2B2B';
  context.stroke(path);
}

// The preview's fill: the plain color, or a rainbow across the stamp. Patterns are left out at this size.
function canvasPreviewPaint(value, size) {
  const { effect, color } = paintParts(value);
  if (effect !== 'rainbow') { return color; }
  const gradient = stampPreview.getContext('2d').createLinearGradient(0, 0, size, size);
  RAINBOW.forEach((stop, index) => gradient.addColorStop(index / (RAINBOW.length - 1), stop));
  return gradient;
}

function hideHover() {
  hoverRing.style.opacity = '0';
  hideFillHover();
}

// A see-through copy of the hovered region in the selected paint, just above the region,
// so brush paint and outlines stay on top of it. The region's own fill is never touched.
let fillHover = null;
let fillHoverKey = '';
let fillHoverPaint = '';

function showFillHover(event) {
  const key = regionKeyAt(event);
  const region = key ? regions.get(key) : null;
  if (!region || fillOf(key) === selectedPaint || ripples.has(key)) {
    hideFillHover();
    return;
  }
  if (fillHover && fillHoverKey === key && fillHoverPaint === selectedPaint) { return; }
  hideFillHover();
  // A deep copy, so a region drawn as a group of shapes is tinted whole.
  fillHover = region.cloneNode(true);
  fillHover.setAttribute('data-snapshot-guide', '');
  const paintValue = fillValue(selectedPaint);
  [fillHover, ...fillHover.querySelectorAll('*')].forEach(element => {
    element.removeAttribute('id');
    element.removeAttribute('data-region');
    if (element.style) {
      element.style.fill = paintValue;
      element.style.stroke = 'none';
    }
  });
  fillHover.style.opacity = '0.45';
  fillHover.style.pointerEvents = 'none';
  region.after(fillHover);
  fillHoverKey = key;
  fillHoverPaint = selectedPaint;
}

function hideFillHover() {
  if (fillHover) { fillHover.remove(); }
  fillHover = null;
  fillHoverKey = '';
  fillHoverPaint = '';
}

// MARK: Color dropper

// A finger or Pencil held still on a colored spot picks that color up: the paint on top if
// there is some, otherwise the region's fill. Holding on white does nothing, so a pause
// before drawing never changes the color.
let hold = null;
const pickBubble = document.getElementById('pick');

function startHold(event) {
  cancelHold();
  if (event.pointerType !== 'touch' && event.pointerType !== 'pen') { return; }
  if (selectedTool === 'eraser') { return; }
  const point = stagePoint(event);
  const pointerId = event.pointerId;
  hold = { pointerId, point, timer: setTimeout(() => finishHold(pointerId), HOLD_MS) };
}

function cancelHold() {
  if (hold) { clearTimeout(hold.timer); }
  hold = null;
}

function moveHold(event) {
  if (!hold || event.pointerId !== hold.pointerId) { return; }
  const point = stagePoint(event);
  if (Math.hypot(point[0] - hold.point[0], point[1] - hold.point[1]) > HOLD_SLOP_POINTS) { cancelHold(); }
}

function finishHold(pointerId) {
  if (!hold || hold.pointerId !== pointerId) { return; }
  const point = hold.point;
  hold = null;
  if (pinch || replaying || replayPreparing) { return; }
  // Slow, small drawing motions must not turn into a color-picking gesture.
  if (active && active.moved) { return; }
  const picked = paintAt(point);
  if (!picked || picked === WHITE || picked === selectedPaint) { return; }
  // The dot or stamp this touch started never lands, and a pending fill never happens.
  if (active && active.pointerId === pointerId) { cancelStroke(); }
  if (tap && tap.pointerId === pointerId) { tap = null; }
  showPickBubble(point, picked);
  post({ kind: 'pick', paint: picked });
}

// The paint string showing at a stage point, or null.
function paintAt(point) {
  if (!view || !inverse) { return null; }
  const art = stageToArt(point);
  const key = regionKeyAtArt(art[0], art[1]);
  const pixel = paintPixel(point);
  // Highlighter is only 40% opaque; a majority-opacity threshold makes it unpickable.
  if (pixel && pixel[3] > 8) {
    const stroke = topStrokeAt(art, key);
    if (stroke) {
      // The magic brush ignores its selected color and paints hues along the path.
      if (stroke.b === 'magic') {
        return '#' + [...pixel].slice(0, 3).map(value => value.toString(16).padStart(2, '0')).join('').toUpperCase();
      }
      return stroke.c === WHITE ? null : stroke.c;
    }
  }
  return key ? fills.get(key) || null : null;
}

function stageToArt(point) {
  // view maps art to canvas pixels; undo it, then undo the pixel ratio.
  const [a, b, c, d, e, f] = view;
  const x = point[0] * ratio - e;
  const y = point[1] * ratio - f;
  const determinant = a * d - b * c;
  return [(d * x - c * y) / determinant, (a * y - b * x) / determinant];
}

// One pixel from the paint layer; reading once keeps a long-press cheap.
function paintPixel(point) {
  const x = Math.floor(point[0] * ratio);
  const y = Math.floor(point[1] * ratio);
  if (x < 0 || y < 0 || x >= paintCanvas.width || y >= paintCanvas.height) { return null; }
  try {
    return paint.getImageData(x, y, 1, 1).data;
  } catch {
    return null;
  }
}

// The newest stroke or stamp drawn over an art point.
function topStrokeAt(art, key) {
  for (let i = strokes.length - 1; i >= 0; i -= 1) {
    const stroke = strokes[i];
    if (stroke.r !== undefined && stroke.r !== key) { continue; }
    if (strokeTouches(stroke, art)) { return stroke; }
  }
  return null;
}

function strokeTouches(stroke, art) {
  const points = stroke.p;
  const [x, y] = art;
  const slack = unitsPerPoint * 2;
  if (stroke.s) {
    if (stroke.s !== 'letters' && stroke.s !== 'numbers') {
      const path = stampPath(stroke, points);
      colorScratch.save();
      colorScratch.lineWidth = stroke.w * STAMP_SCALE * 0.12;
      colorScratch.lineCap = 'round';
      colorScratch.lineJoin = 'round';
      const hit = colorScratch.isPointInPath(path, x, y) || colorScratch.isPointInStroke(path, x, y);
      colorScratch.restore();
      return hit;
    }
    for (let i = 0; i < points.length; i += 2) {
      if (Math.hypot(points[i] - x, points[i + 1] - y) <= stroke.w * STAMP_SCALE + slack) { return true; }
    }
    return false;
  }
  if (points.length === 2) { return Math.hypot(points[0] - x, points[1] - y) <= widthAt(stroke, 0) / 2 + slack; }
  if (!stroke.f && !['spray', 'sparkle', 'magic'].includes(stroke.b)) {
    colorScratch.save();
    colorScratch.lineWidth = stroke.w;
    colorScratch.lineCap = ['chalk', 'highlighter'].includes(stroke.b) ? 'butt' : 'round';
    colorScratch.lineJoin = stroke.b === 'highlighter' ? 'bevel' : 'round';
    if (stroke.b === 'dotted') { colorScratch.setLineDash([0, stroke.w * 1.7]); }
    if (stroke.b === 'dashed') { colorScratch.setLineDash([stroke.w * 1.2, stroke.w * 1.1]); }
    if (stroke.b === 'chalk') { colorScratch.setLineDash([stroke.w * 0.55, stroke.w * 0.09]); }
    const hit = colorScratch.isPointInStroke(smoothPath(points), x, y);
    colorScratch.restore();
    return hit;
  }
  for (let i = 2; i < points.length; i += 2) {
    const reach = Math.max(widthAt(stroke, i / 2 - 1), widthAt(stroke, i / 2)) / 2 + slack;
    if (distanceToSegment(x, y, points[i - 2], points[i - 1], points[i], points[i + 1]) <= reach) { return true; }
  }
  return false;
}

function distanceToSegment(x, y, x1, y1, x2, y2) {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const length = dx * dx + dy * dy;
  const t = length ? Math.max(0, Math.min(1, ((x - x1) * dx + (y - y1) * dy) / length)) : 0;
  return Math.hypot(x - (x1 + t * dx), y - (y1 + t * dy));
}

// A bubble of the picked color pops up just above the finger, then fades.
function showPickBubble(point, picked) {
  const { effect, color } = paintParts(picked);
  pickBubble.style.background = effect === 'rainbow' ? `conic-gradient(${RAINBOW.join(', ')}, ${RAINBOW[0]})` : color;
  // translate, not transform: the pop's scale would otherwise shrink the offset too.
  pickBubble.style.translate = `${point[0]}px ${Math.max(36, point[1] - 64)}px`;
  if (pickBubble.animate) {
    pickBubble.animate([
      { opacity: 0, scale: '0.3' },
      { opacity: 1, scale: '1.15', offset: 0.2 },
      { opacity: 1, scale: '1', offset: 0.35 },
      { opacity: 1, scale: '1', offset: 0.75 },
      { opacity: 0, scale: '0.8' }
    ], { duration: 900, easing: 'ease-out' });
  }
}

// MARK: Input

function capture(event) {
  try {
    stage.setPointerCapture(event.pointerId);
  } catch {
    // Capture is an optimization; input still works without it.
  }
}

// A second finger soon after the first turns both into a zoom; later on it is a resting hand.
function pinchStartFor(event) {
  if (event.pointerType !== 'touch') { return null; }
  if (tap && tap.pointerType === 'touch') { return [tap.pointerId, tap.point]; }
  if (active && active.pointerType === 'touch' && (!active.moved || event.timeStamp - active.startTime < PINCH_GRACE_MS)) {
    return [active.pointerId, active.point];
  }
  return null;
}

// A bucket tap fills the region under it. 'move' only moves the page.
function applyTap(tool, key, art) {
  if (tool === 'move') { return; }
  const region = regions.get(key);
  if (region) { fillRegion(region, selectedPaint, art); }
}

// MARK: VoiceOver

// Each part is a button VoiceOver can find: "Part 3, Blue" or "Part 3, Not colored".
// Double-tapping one fills it with the current paint (the eraser clears it). Swift passes the words,
// in the device's language, and the palette's color names.
let a11y = { part: 'Part', empty: 'Not colored', colored: 'Colored', names: {} };
const regionNumbers = new Map();
let lastPointerAt = -10000;

function setAccessibilityText(text) {
  a11y = { ...a11y, ...(text || {}) };
  let number = 0;
  regions.forEach((region, id) => {
    number += 1;
    regionNumbers.set(id, number);
    region.setAttribute('role', 'button');
    relabelRegion(id);
  });
}

function regionLabel(id) {
  const fill = fills.get(id);
  const state = !fill ? a11y.empty
    : fill === 'rainbow' ? (a11y.names.rainbow || a11y.colored)
    : (a11y.names[paintParts(fill).color] || a11y.colored);
  return `${a11y.part} ${regionNumbers.get(id)}, ${state}`;
}

function relabelRegion(id) {
  const region = regions.get(id);
  if (region && regionNumbers.has(id)) { region.setAttribute('aria-label', regionLabel(id)); }
}

// VoiceOver's double-tap arrives as a click with no touch before it; real taps already filled.
svg.addEventListener('click', event => {
  if (performance.now() - lastPointerAt < 800 || replaying || replayPreparing) { return; }
  if (inputMode !== 'draw') {
    event.preventDefault();
    if (inputMode === 'dismiss') { post({ kind: 'interaction' }); }
    return;
  }
  const region = event.target && event.target.closest ? event.target.closest('[data-region]') : null;
  if (!region) { return; }
  event.preventDefault();
  const paint = selectedTool === 'eraser' ? WHITE : selectedPaint;
  if (fillRegion(region, paint, null)) {
    post({ kind: 'sound', name: 'fill', paint: paint === WHITE ? undefined : paint });
  }
  post({ kind: 'announce', text: regionLabel(region.dataset.region) });
});

// MARK: Drag to fill

// A finger dragged with the bucket (page not zoomed in) fills every part it passes over,
// each once, starting with the part it began on. The whole drag is one step to undo.
function dragFillTo(event) {
  const samples = event.getCoalescedEvents ? event.getCoalescedEvents() : [];
  (samples.length ? samples : [event]).forEach(sample => dragFillSegment(sample));
}

function dragFillSegment(event) {
  if (!tap.filled) {
    tap.filled = new Map();
    dragFillKey(tap.key, tap.art);
  }
  const start = tap.lastFillPoint || tap.point;
  const end = stagePoint(event);
  // Sample the travelled path, not just the delivered events: a quick sweep can cross
  // several small parts between frames. Bound the work for unusually large pointer jumps.
  const steps = Math.min(256, Math.max(1, Math.ceil(Math.hypot(end[0] - start[0], end[1] - start[1]) / 2)));
  for (let step = 1; step <= steps; step += 1) {
    const progress = step / steps;
    const sample = {
      clientX: stageLeft + start[0] + (end[0] - start[0]) * progress,
      clientY: stageTop + start[1] + (end[1] - start[1]) * progress,
      target: event.target || stage
    };
    dragFillKey(regionKeyAt(sample), toArtPoint(sample));
  }
  tap.lastFillPoint = end;
}

function dragFillKey(key, art) {
  const region = regions.get(key);
  if (!region || tap.filled.has(key)) { return; }
  const previous = fillOf(key);
  if (!wouldFill(key, selectedPaint)) { return; }
  tap.filled.set(key, { paint: previous, order: fillOrder.get(key) });
  setFill(key, selectedPaint);
  refreshEraserMarks();
  if (tap.filled.size === 1) { postHistory(); }
  startRipple(key, previous, selectedPaint, art);
  drawingFeedback(tap, 'fill', selectedPaint);
}

// Ends a drag fill (the finger lifted, or the touch turned into a pinch) as one undo step.
function finishDragFill() {
  if (!tap || !tap.filled) { return false; }
  const changes = [...tap.filled].map(([id, previous]) => ({ id, previous: previous.paint,
    previousOrder: previous.order, next: fillOf(id), nextOrder: fillOrder.get(id) }));
  if (changes.length) {
    record({ kind: 'batch', changes });
    announceIfComplete();
  }
  return true;
}

// Save completed input before toolbar actions, resizing, or leaving the app. Pending
// bucket taps stay taps until lift; a drag already on the page becomes one undoable action.
function settleDrawing() {
  cancelHold();
  if (active) { finishStroke(); }
  finishDragFill();
  tap = null;
}

function waitForDeferredInput(command) {
  if (!deferredInput.length) { return false; }
  // Keep commands in the same timeline: stroke, undo, then another stroke must
  // not become two strokes followed by undoing the wrong one.
  deferredInput.push({ phase: 'command', command });
  return true;
}

function requestArtworkFlush() {
  if (deferredInput.length) { flushAfterDeferredInput = true; }
  settleDrawing();
  endReplay();
  cancelMagic();
  flushState();
}

function inputSettings() {
  return { selectedPaint, selectedTool, selectedStamp, selectedBrush, brushSize, mirrorMode, pencilOnly };
}

function restoreInputSettings(settings) {
  ({ selectedPaint, selectedTool, selectedStamp, selectedBrush, brushSize, mirrorMode, pencilOnly } = settings);
}

function deferPointer(phase, event) {
  event.preventDefault();
  if (phase === 'down') {
    capture(event);
    deferredPointers.add(event.pointerId);
  }
  // Use the visible transform, including an in-progress keyboard zoom animation,
  // rather than its destination. The mark belongs under the actual Pencil tip.
  const transform = getComputedStyle(layers).transform;
  const visual = new DOMMatrix(transform === 'none' ? undefined : transform).inverse();
  const x = event.clientX - stageLeft;
  const y = event.clientY - stageTop;
  const art = stageToArt([visual.a * x + visual.c * y + visual.e, visual.b * x + visual.d * y + visual.f]);
  deferredInput.push({ phase, art, settings: inputSettings(), pointerId: event.pointerId,
    pointerType: event.pointerType, pressure: event.pressure, buttons: event.buttons,
    button: event.button, timeStamp: event.timeStamp });
  // Thin move history if WebKit takes unusually long. Preserve every gesture boundary.
  if (deferredInput.length > 2048) {
    deferredInput = deferredInput.filter((sample, index) => sample.phase !== 'move' || index % 2 === 0);
  }
  if (phase === 'up' || phase === 'cancel') { deferredPointers.delete(event.pointerId); }
  if (phase === 'down') { postHistory(); }
}

function drainDeferredInput() {
  if (zoomPending || mapPending || pinch || !view || !deferredInput.length) { return; }
  const samples = deferredInput;
  deferredInput = [];
  deferredPointers.clear();
  const settings = inputSettings();
  try {
    samples.forEach(sample => {
      if (sample.phase === 'command') {
        sample.command();
        return;
      }
      restoreInputSettings(sample.settings);
      const [x, y] = sample.art;
      const event = { ...sample, target: stage, preventDefault() {},
        deferred: true,
        clientX: (view[0] * x + view[2] * y + view[4]) / ratio + stageLeft,
        clientY: (view[1] * x + view[3] * y + view[5]) / ratio + stageTop,
        type: sample.phase === 'up' ? 'pointerup' : 'pointercancel' };
      if (sample.phase === 'down') { beginPointer(event); }
      else if (sample.phase === 'move') { movePointer(event); }
      else { endPointer(event); }
    });
  } finally {
    restoreInputSettings(settings);
  }
  if (flushAfterDeferredInput) {
    flushAfterDeferredInput = false;
    requestArtworkFlush();
  }
}

function beginPointer(event) {
  if (event.pointerType === 'mouse' && event.button !== 0) { return; }
  lastPointerAt = performance.now();
  if (!event.deferred && (inputMode !== 'draw' || ignoredPointers.size)) {
    event.preventDefault();
    capture(event);
    ignoredPointers.add(event.pointerId);
    if (inputMode === 'dismiss') { post({ kind: 'interaction' }); }
    return;
  }
  if (event.pointerType === 'pen') { penSeen = true; }
  if (!view) { return; }
  hideHover();
  // A tap during preparation or playback skips to the finished picture.
  if (replaying || replayPreparing) {
    event.preventDefault();
    endReplay();
    return;
  }

  cancelHold();
  if (pinch && event.pointerType === 'pen') {
    // Prefer the Pencil over a resting hand without snapping the page back.
    pinch = null;
    deferPointer('down', event);
    commitZoom();
    return;
  }
  if (pinch) {
    if (event.pointerType === 'touch') {
      event.preventDefault();
      capture(event);
      pinch.points.set(event.pointerId, stagePoint(event));
      rebasePinch();
    }
    if (event.pointerType === 'touch') { trackFingerTap(event.pointerId, stagePoint(event), true); }
    return;
  }

  const first = pinchStartFor(event);
  if (first && first[0] !== event.pointerId) {
    event.preventDefault();
    capture(event);
    if (active) { cancelStroke(); }
    finishDragFill();
    tap = null;
    beginPinch([first, [event.pointerId, stagePoint(event)]]);
    return;
  }

  if (active || tap) {
    // Prefer the Pencil: a pen landing during a finger stroke means that touch was a palm.
    const current = active || tap;
    if (event.pointerType !== 'pen' || current.pointerType === 'pen') { return; }
    if (active) { cancelStroke(); }
    finishDragFill();
    tap = null;
  }
  // The page is about to be re-rendered at a new zoom; wait for it so strokes land where they look.
  if (zoomPending || mapPending) {
    if (event.pointerType !== 'touch') {
      deferPointer('down', event);
      if (event.pointerType === 'pen' && zoomAnimationTimer !== null) {
        stopZoomAnimation(true);
        commitZoom();
      }
    }
    return;
  }

  event.preventDefault();
  post({ kind: 'interaction' });

  // Taps on an outline or a whisker still fill the region underneath.
  const fingerMovesOnly = pencilOnly && penSeen && event.pointerType === 'touch' && selectedTool !== 'bucket';
  // Stamps go down like strokes: a tap places one, a drag leaves a trail.
  if (selectedTool === 'bucket' || fingerMovesOnly) {
    if (event.pointerType === 'touch') {
      // Fingers fill and stamp on lift, so the start of a pinch or a pan never does.
      capture(event);
      tap = { pointerId: event.pointerId, pointerType: event.pointerType, tool: fingerMovesOnly ? 'move' : selectedTool, point: stagePoint(event), art: toArtPoint(event), key: regionKeyAt(event) };
      startHold(event);
      return;
    }
    // Apple Pencil and a pointer fill straight away, and keep filling as they drag.
    if (selectedTool === 'bucket') {
      capture(event);
      tap = { pointerId: event.pointerId, pointerType: event.pointerType, tool: 'bucket', point: stagePoint(event), art: toArtPoint(event), key: regionKeyAt(event), filled: new Map() };
      dragFillKey(tap.key, tap.art);
      return;
    }
    applyTap(selectedTool, regionKeyAt(event), toArtPoint(event));
    return;
  }

  beginStroke(event);
  startHold(event);
}
stage.addEventListener('pointerdown', beginPointer);

function movePointer(event) {
  if (!event.deferred && ignoredPointers.has(event.pointerId)) {
    event.preventDefault();
    return;
  }
  if (deferredPointers.has(event.pointerId)) {
    const samples = event.getCoalescedEvents ? event.getCoalescedEvents() : [];
    (samples.length ? samples : [event]).forEach(sample => deferPointer('move', sample));
    return;
  }
  if (event.pointerType === 'pen') { penSeen = true; }
  moveHold(event);
  if (event.pointerType !== 'touch' && event.buttons === 0) {
    showHover(event);
    return;
  }

  if (pinch) {
    trackFingerTap(event.pointerId, stagePoint(event), false);
    if (!pinch.points.has(event.pointerId)) { return; }
    event.preventDefault();
    pinch.points.set(event.pointerId, stagePoint(event));
    updatePinch();
    return;
  }

  if (tap && event.pointerId === tap.pointerId) {
    event.preventDefault();
    // Zoomed in, dragging with the bucket moves the page around; zoomed out, it fills as it goes.
    const point = stagePoint(event);
    if (tap.filled) {
      dragFillTo(event);
      return;
    }
    if (isIdentity(target) && tap.tool === 'bucket' && Math.hypot(point[0] - tap.point[0], point[1] - tap.point[1]) > PAN_SLOP_POINTS) {
      cancelHold();
      dragFillTo(event);
      return;
    }
    if (!isIdentity(target) && Math.hypot(point[0] - tap.point[0], point[1] - tap.point[1]) > PAN_SLOP_POINTS) {
      const start = [tap.pointerId, tap.point];
      tap = null;
      beginPinch([start]);
      pinch.points.set(event.pointerId, point);
      updatePinch();
    }
    return;
  }

  if (!active || event.pointerId !== active.pointerId) { return; }
  event.preventDefault();
  active.point = stagePoint(event);

  const samples = event.getCoalescedEvents ? event.getCoalescedEvents() : [];
  (samples.length ? samples : [event]).forEach(sample => addPoint(sample));

  active.predicted = [];
  if (event.getPredictedEvents) {
    // Prediction only bridges the next display frame. Longer guesses visibly hook
    // around corners and then snap back when the actual Pencil position arrives.
    const last = active.stroke.p.slice(-2);
    const reach = Math.max(active.stroke.w, 24 * unitsPerPoint);
    event.getPredictedEvents().slice(0, 4).forEach(predicted => {
      if (predicted.timeStamp < event.timeStamp || predicted.timeStamp - event.timeStamp > 20) { return; }
      const point = toArtPoint(predicted);
      if (Math.hypot(point[0] - last[0], point[1] - last[1]) <= reach) {
        active.predicted.push(...point);
      }
    });
  }
  requestLiveFrame();
}
stage.addEventListener('pointermove', movePointer);

const endPointer = event => {
  if (!event.deferred && ignoredPointers.delete(event.pointerId)) {
    event.preventDefault();
    return;
  }
  if (deferredPointers.has(event.pointerId)) {
    deferPointer(event.type === 'pointerup' ? 'up' : 'cancel', event);
    return;
  }
  if (hold && event.pointerId === hold.pointerId) { cancelHold(); }
  if (pinch) {
    if (!pinch.points.delete(event.pointerId)) { return; }
    if (event.type !== 'pointerup') { pinch.fingerTap = null; }
    event.preventDefault();
    if (pinch.points.size) {
      rebasePinch();
    } else {
      if (event.type === 'pointerup') { finishFingerTap(); }
      pinch = null;
      commitZoom();
    }
    return;
  }

  if (tap && event.pointerId === tap.pointerId) {
    event.preventDefault();
    if (event.type === 'pointerup' && (tap.filled || (tap.tool === 'bucket' && isIdentity(target) &&
        Math.hypot(event.clientX - stageLeft - tap.point[0], event.clientY - stageTop - tap.point[1]) > PAN_SLOP_POINTS))) {
      dragFillTo(event);
    }
    const { key, art, tool } = tap;
    const dragged = finishDragFill();
    tap = null;
    if (event.type === 'pointerup' && !dragged) { applyTap(tool, key, art); }
    return;
  }

  if (!active || event.pointerId !== active.pointerId) { return; }
  event.preventDefault();
  if (event.type === 'pointerup') { addPoint(event, true); }
  finishStroke();
};
stage.addEventListener('pointerup', endPointer);
stage.addEventListener('pointerleave', hideHover);
stage.addEventListener('pointercancel', endPointer);
stage.addEventListener('lostpointercapture', endPointer);
stage.addEventListener('touchstart', event => event.preventDefault(), { passive: false });
stage.addEventListener('contextmenu', event => event.preventDefault());

// Leaving can't wait for a magic fill to finish popping in, so it shows every color at once and saves.
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'hidden') { requestArtworkFlush(); }
});
window.addEventListener('pagehide', requestArtworkFlush);

// MARK: Setup

buildOutline();
createMirrorLine();
svg.querySelectorAll('[data-region]').forEach(region => {
  regions.set(region.dataset.region, region);
  regionKeys.push(region.dataset.region);
  region.style.fill = WHITE;
});
layout();
new ResizeObserver(layout).observe(stage);

post({ kind: 'ready' });
