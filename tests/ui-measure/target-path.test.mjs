// Tests for ui-measure's focus target path walker. A fake CDP sender serves a
// fixed node tree, so no browser runs.
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { isDeepStrictEqual } from 'node:util';

const here = dirname(fileURLToPath(import.meta.url));
const lib = join(here, '..', '..', 'skills', 'developing-user-interfaces', 'scripts', 'ui-measure-lib');

let failed = 0;
const report = (name, ok, detail = '') => {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${name}${ok ? '' : ` ${detail}`}`);
  if (!ok) failed += 1;
};

console.log('ui-measure: focus target paths');

let documentParams;
let resolveTargetPath;
try {
  ({ documentParams, resolveTargetPath } = await import(join(lib, 'target-path.mjs')));
} catch (e) {
  report('target-path.mjs loads', false, String(e.message).split('\n')[0]);
  process.exit(1);
}

// The document (1) holds #light (2), #first (3) and #bare (6). #first's shadow
// root (4) holds #inner (5); #bare has no shadow root. A selector a node does
// not hold yields nodeId 0, as DOM.querySelector does.
const ROOT = { nodeId: 1 };
const QUERIES = { 1: { '#light': 2, '#first': 3, '#bare': 6 }, 4: { '#inner': 5 } };
const SHADOWS = { 3: [{ nodeId: 4 }] };
function fakeSend(method, params) {
  if (method === 'DOM.querySelector') return Promise.resolve({ nodeId: QUERIES[params.nodeId]?.[params.selector] ?? 0 });
  if (method === 'DOM.describeNode') {
    if (params.depth !== 1 || params.pierce !== true) return Promise.reject(new Error(`unexpected describeNode ${JSON.stringify(params)}`));
    const shadowRoots = SHADOWS[params.nodeId];
    return Promise.resolve({ node: { nodeId: params.nodeId, ...(shadowRoots ? { shadowRoots } : {}) } });
  }
  return Promise.reject(new Error(`unexpected method ${method}`));
}

async function outcome(target) {
  try {
    return { nodeId: await resolveTargetPath(fakeSend, ROOT, target) };
  } catch (e) {
    return { error: e.message };
  }
}

{
  const r = await outcome('#light');
  report('a string target resolves', r.nodeId === 2, JSON.stringify(r));
}
{
  const r = await outcome(['#first', '#inner']);
  report('a two-step path resolves through shadowRoots[0]', r.nodeId === 5, JSON.stringify(r));
}
{
  const r = await outcome(['#first', '#gone']);
  report('a missing inner step throws the matches-no-element message',
    r.error === 'the focus target #first >>> #gone matches no element', JSON.stringify(r));
}
{
  const r = await outcome(['#bare', '#inner']);
  report('a host without a shadow root throws the same way',
    r.error === 'the focus target #bare >>> #inner matches no element', JSON.stringify(r));
}
{
  const params = documentParams(['#skip', '#menu']);
  report('plain selector targets get the shallow document',
    isDeepStrictEqual(params, {}), JSON.stringify(params));
}
{
  const params = documentParams([['#first', '#inner']]);
  report('a shadow path target gets the pierced document',
    isDeepStrictEqual(params, { depth: -1, pierce: true }), JSON.stringify(params));
}
{
  const params = documentParams(['#skip', ['#first', '#inner']]);
  report('mixed targets get the pierced document',
    isDeepStrictEqual(params, { depth: -1, pierce: true }), JSON.stringify(params));
}

process.exit(failed ? 1 : 0);
