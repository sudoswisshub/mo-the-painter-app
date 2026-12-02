// Run with: node --test Tests/Canvas
// These check the canvas's pure logic. They do not cover WebKit rendering, touch delivery or Apple Pencil.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadCanvas } from './harness.mjs';

const NAMES = [
  'normalizeColor', 'normalizePaint', 'shade', 'lettersIn', 'setLetters', 'peekLetters', 'stepLetters',
  'peekNumbers', 'stepNumbers', 'stampPosition', 'restoreStampPosition', 'unionRect', 'distanceToSegment',
  'parseStroke', 'serializeArtworkState', 'importArtworkState', 'round', 'round2',
  'isEraserMark', 'coversMark', 'fillOrder', 'currentOrder: () => nextOrder',
];
const load = options => loadCanvas(NAMES, options);

test('the page reports ready once loaded', () => {
  const messages = [];
  load({ messages });
  assert.equal(JSON.stringify(messages.at(-1)), '{"kind":"ready"}');
});

test('colors normalize to uppercase hex, and junk falls back to white', () => {
  const c = load();
  assert.equal(c.normalizeColor('#abc'), '#AABBCC');
  assert.equal(c.normalizeColor('#ff8800'), '#FF8800');
  assert.equal(c.normalizeColor('rgb(0, 128, 255)'), '#0080FF');
  assert.equal(c.normalizeColor(''), '#FFFFFF');
  assert.equal(c.normalizeColor(null), '#FFFFFF');
  // An unparseable value keeps the scratch black, not the previous color.
  assert.equal(c.normalizeColor('not a color'), '#000000');
});

test('paints keep their effect prefix only for known effects', () => {
  const c = load();
  assert.equal(c.normalizePaint('rainbow'), 'rainbow');
  assert.equal(c.normalizePaint('glitter:#f00'), 'glitter:#FF0000');
  assert.equal(c.normalizePaint('stripes:#123456'), 'stripes:#123456');
  assert.equal(c.normalizePaint('bogus:#123456'), '#000000');
});

test('shade lightens toward white and darkens toward black', () => {
  const c = load();
  assert.equal(c.shade('#808080', 1), '#FFFFFF');
  assert.equal(c.shade('#808080', -1), '#000000');
  assert.equal(c.shade('#808080', 0), '#808080');
  assert.equal(c.shade('#000000', 0.5), '#808080');
});

test('letter stamps keep accents and emoji families together', () => {
  const c = load();
  const family = '\u{1F468}‍\u{1F469}‍\u{1F467}';
  assert.deepEqual(c.lettersIn(`É${family}`), ['É', family]);
  c.setLetters(` A n a `);
  assert.equal(c.peekLetters(5), 'AnaAn');
});

test('letter and number sequences wrap and resume from a saved position', () => {
  const c = load();
  c.setLetters('Mia');
  c.stepLetters(4);
  assert.equal(c.peekLetters(2), 'ia');
  c.stepNumbers(12);
  assert.deepEqual(c.peekNumbers(3), [3, 4, 5]);
  const saved = JSON.parse(JSON.stringify(c.stampPosition()));

  const reopened = load();
  reopened.setLetters('Mia');
  reopened.restoreStampPosition(saved);
  assert.equal(reopened.peekLetters(1), 'i');
  assert.deepEqual(reopened.peekNumbers(1), [3]);

  // A position saved for a different name starts the letters over but keeps the numbers.
  reopened.setLetters('Leo');
  reopened.restoreStampPosition(saved);
  assert.equal(reopened.peekLetters(1), 'L');
  assert.deepEqual(reopened.peekNumbers(1), [3]);

  // Negative steps (undo) wrap backward.
  reopened.stepNumbers(-3);
  assert.deepEqual(reopened.peekNumbers(1), [10]);
});

test('saved strokes are validated before use', () => {
  const c = load();
  assert.equal(c.parseStroke(null), null);
  assert.equal(c.parseStroke({ p: [1] }), null);
  assert.equal(c.parseStroke({ p: [0, 0, Infinity, 1] }), null);
  assert.equal(c.parseStroke({ p: [0, 0, 'x', 1] }), null);

  const stroke = c.parseStroke({ c: '#f00', w: -4, p: [0, 0, 10, 10, 5], s: 'not-a-stamp', b: 'nope' });
  assert.deepEqual({ ...stroke, p: [...stroke.p] }, { c: '#FF0000', w: 22, p: [0, 0, 10, 10] });

  const numbers = c.parseStroke({ c: '#000', w: 30, p: [0, 0, 1, 1], s: 'numbers', n: [0, 4.6, 99, 'x'] });
  assert.deepEqual([...numbers.n], [1, 5, 10, 1]);

  const pressure = c.parseStroke({ c: '#000', w: 10, p: [0, 0, 1, 1], f: [9, 0.1] });
  assert.deepEqual([...pressure.f], [2, 0.3]);
  // Pressure factors that don't match the point count are dropped.
  assert.equal(c.parseStroke({ c: '#000', w: 10, p: [0, 0, 1, 1], f: [1] }).f, undefined);
});

test('spray speck size is clamped to the brush width', () => {
  const c = load();
  const spray = d => c.parseStroke({ c: '#000', w: 20, p: [0, 0, 1, 1], b: 'spray', d }).d;
  assert.equal(spray(100), 8);
  assert.equal(spray(0.01), 20 * 0.07);
  assert.equal(spray(3), 3);
  assert.equal(spray(-1), undefined);
});

test('artwork state round-trips through save and reopen', () => {
  const c = load();
  const saved = JSON.stringify({
    fills: {},
    strokes: [
      { c: '#ff0000', w: 12, p: [1, 2, 3, 4], b: 'watercolor', q: 3 },
      { c: '#00aa00', w: 40, p: [5, 5, 6, 6], s: 'numbers', n: [1, 2, 3], q: 4 },
    ],
  });
  c.importArtworkState(saved);
  const state = JSON.parse(c.serializeArtworkState());
  assert.equal(state.strokes.length, 2);
  assert.equal(state.strokes[0].c, '#FF0000');
  assert.equal(state.strokes[0].b, 'watercolor');
  // Older files without a saved stamp position continue after the last number trail.
  assert.deepEqual(state.stamps.number, 3);
});

test('malformed saved state is ignored instead of clearing the page', () => {
  const c = load();
  c.importArtworkState(JSON.stringify({ fills: {}, strokes: [{ c: '#000', w: 5, p: [0, 0, 1, 1] }] }));
  for (const bad of ['{', '[]', '{"fills":[],"strokes":[]}', '{"fills":{}}', 'null']) {
    c.importArtworkState(bad);
    assert.equal(JSON.parse(c.serializeArtworkState()).strokes.length, 1, bad);
  }
});

test('a name page saves its name only once something is drawn', () => {
  const c = load({ name: 'Zoë' });
  assert.equal(JSON.parse(c.serializeArtworkState()).name, undefined);
  c.importArtworkState(JSON.stringify({ fills: {}, strokes: [{ c: '#000', w: 5, p: [0, 0, 1, 1] }] }));
  assert.equal(JSON.parse(c.serializeArtworkState()).name, 'Zoë');

  const other = load();
  other.importArtworkState(JSON.stringify({ fills: {}, strokes: [{ c: '#000', w: 5, p: [0, 0, 1, 1] }] }));
  assert.equal(JSON.parse(other.serializeArtworkState()).name, undefined);
});

test('geometry helpers', () => {
  const c = load();
  assert.deepEqual([...c.unionRect([0, 0, 10, 10], [5, -5, 10, 10])], [0, -5, 15, 15]);
  assert.equal(c.distanceToSegment(5, 5, 0, 0, 10, 0), 5);
  assert.equal(c.distanceToSegment(-3, 4, 0, 0, 10, 0), 5);
  assert.equal(c.distanceToSegment(3, 4, 0, 0, 0, 0), 5);
  assert.equal(c.round(1.26), 1.3);
  assert.equal(c.round2(1.256), 1.26);
});

test('only plain unclipped white marks count as eraser marks', () => {
  const c = load();
  const mark = { c: '#FFFFFF', w: 10, p: [0, 0, 5, 5] };
  assert.equal(c.isEraserMark(mark), true);
  assert.equal(c.isEraserMark({ ...mark, r: 'head' }), false);
  assert.equal(c.isEraserMark({ ...mark, r: '' }), false);
  assert.equal(c.isEraserMark({ ...mark, s: 'star' }), false);
  assert.equal(c.isEraserMark({ ...mark, b: 'crayon' }), false);
  assert.equal(c.isEraserMark({ ...mark, c: '#FF0000' }), false);
  // The order is kept for eraser marks and dropped from anything else.
  assert.equal(c.parseStroke({ ...mark, e: 4 }).e, 4);
  assert.equal(c.parseStroke({ ...mark, e: 'x' }).e, undefined);
  assert.equal(c.parseStroke({ ...mark, r: 'head', e: 4 }).e, undefined);
});

test('a fill covers the eraser marks made before it, and only those', () => {
  const c = load();
  const mark = { c: '#FFFFFF', w: 10, p: [0, 0], e: 4 };
  assert.equal(c.coversMark('head', mark), false);
  c.fillOrder.set('head', 4);
  assert.equal(c.coversMark('head', mark), false);
  c.fillOrder.set('head', 5);
  assert.equal(c.coversMark('head', mark), true);
  assert.equal(c.coversMark('body', mark), false);
  assert.equal(c.coversMark('head', { ...mark, e: undefined }), false);
});

test('older drawings open as they were left; only new fills cover their eraser marks', () => {
  const c = load();
  const erased = { c: '#ffffff', w: 10, p: [0, 0, 5, 5], q: 2 };
  c.importArtworkState(JSON.stringify({ fills: {}, strokes: [erased, { c: '#ff0000', w: 5, p: [1, 1, 2, 2], r: 'head', q: 7 }] }));
  const [mark, paint] = JSON.parse(c.serializeArtworkState()).strokes;
  assert.equal(mark.e, 7);
  assert.equal(mark.q, 2);
  assert.equal(paint.e, undefined);
  // Saved again and reopened, the mark keeps its place, and new fills still land after it.
  c.importArtworkState(JSON.stringify({ fills: {}, strokes: [{ ...erased, e: 9 }] }));
  assert.equal(JSON.parse(c.serializeArtworkState()).strokes[0].e, 9);
  c.fillOrder.set('head', c.currentOrder());
  assert.equal(c.coversMark('head', { e: 9 }), true);
});
