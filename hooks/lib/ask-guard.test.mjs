// Unit matrix for the asking guard. Each case writes a throwaway transcript
// and runs main() in-process with XDG_CACHE_HOME in a temporary directory.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { MIN_WORDS, MAX_REFUSALS, MARKER, REFUSAL, screen, precedingText, decide, main } from './ask-guard.mjs';

const SID = 's-ask';
const words = (n) => Array.from({ length: n }, (_, i) => `w${i}`).join(' ');
const prompt = (text) => ({ type: 'user', isSidechain: false, message: { role: 'user', content: text } });
const said = (text, extra = {}) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [{ type: 'text', text }] }, ...extra });
const thought = (text) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [{ type: 'thinking', thinking: text }] } });
const call = (id, name = 'Bash', before = null) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [...(before ? [{ type: 'text', text: before }] : []), { type: 'tool_use', id, name, input: {} }] } });
const result = (id, text = 'ok') => ({ type: 'user', isSidechain: false, message: { role: 'user', content: [{ type: 'tool_result', tool_use_id: id, content: [{ type: 'text', text }] }] } });

function env() {
  const dir = mkdtempSync(join(tmpdir(), 'ask-guard-'));
  return { dir, transcript: join(dir, 't.jsonl'), cache: join(dir, 'cache') };
}
function write(e, recs) { writeFileSync(e.transcript, recs.map((r) => JSON.stringify(r)).join('\n') + '\n'); }
function payload(e, extra = {}) { return JSON.stringify({ session_id: SID, transcript_path: e.transcript, hook_event_name: 'PreToolUse', tool_name: 'AskUserQuestion', tool_input: { questions: [] }, tool_use_id: 'toolu_ask', ...extra }); }
function run(e, extra = {}) { return main(payload(e, extra), { XDG_CACHE_HOME: e.cache, HOME: e.dir }); }
function log(e) { const p = join(e.cache, 'hyperpowers', 'ask-guard', `${SID}.jsonl`); return existsSync(p) ? readFileSync(p, 'utf8').trim().split('\n').map((l) => JSON.parse(l)) : []; }
const denied = (r) => r.stdout !== '' && JSON.parse(r.stdout).hookSpecificOutput.permissionDecision === 'deny';

test('screen passes everything but a main-session AskUserQuestion with an id and a transcript', () => {
  const base = { session_id: SID, transcript_path: '/t', tool_name: 'AskUserQuestion', tool_use_id: 'x' };
  assert.ok(screen(base));
  assert.equal(screen({ ...base, tool_name: 'Bash' }), null);
  assert.equal(screen({ ...base, agent_id: 'a1' }), null);
  assert.equal(screen({ ...base, session_id: '../x' }), null);
  assert.equal(screen({ ...base, tool_use_id: '' }), null);
  assert.equal(screen({ ...base, transcript_path: '' }), null);
  assert.equal(screen(null), null);
  assert.equal(screen([]), null);
});

test('a widget call with no text since the last tool result is refused', () => {
  const e = env();
  write(e, [prompt('fix the bug'), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion')]);
  const r = run(e);
  assert.ok(denied(r));
  assert.equal(JSON.parse(r.stdout).hookSpecificOutput.permissionDecisionReason, REFUSAL);
  assert.ok(REFUSAL.startsWith(MARKER));
  const l = log(e);
  assert.equal(l.length, 1);
  assert.deepEqual(Object.keys(l[0]), ['ts', 'session', 'tool_use_id', 'decision', 'reason', 'words']);
  assert.equal(l[0].decision, 'deny'); assert.equal(l[0].reason, 'no-context'); assert.equal(l[0].words, 0); assert.equal(l[0].tool_use_id, 'toolu_ask');
});

test('a paragraph in an earlier record of the same turn passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1'), said(words(MIN_WORDS + 10)), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'context-sent');
});

test('a paragraph before the call in the same record passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion', words(MIN_WORDS))]);
  assert.equal(run(e).stdout, '');
});

test('the word floor: one word short is refused, the floor passes', () => {
  const e1 = env(); write(e1, [prompt('fix'), said(words(MIN_WORDS - 1)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e1)));
  const e2 = env(); write(e2, [prompt('fix'), said(words(MIN_WORDS)), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e2).stdout, '');
});

test('text before the last tool result does not count', () => {
  const e = env();
  write(e, [prompt('fix'), said(words(200)), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('text before the prompt does not count', () => {
  const e = env();
  write(e, [said(words(200)), prompt('go on'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('thinking, sidechain and meta records do not count', () => {
  const e = env();
  write(e, [prompt('fix'), thought(words(100)), said(words(100), { isSidechain: true }), said(words(100), { isMeta: true }), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('a retry straight after one refusal is refused again', () => {
  const e = env();
  write(e, [prompt('fix'), thought(words(60)), call('a1', 'AskUserQuestion'), result('a1', REFUSAL), thought(words(60)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
  assert.equal(log(e)[0].reason, 'no-context');
});

test('after MAX_REFUSALS refusals in a row the next attempt passes', () => {
  const e = env();
  assert.equal(MAX_REFUSALS, 2);
  write(e, [prompt('fix'), call('a1', 'AskUserQuestion'), result('a1', REFUSAL), call('a2', 'AskUserQuestion'), result('a2', REFUSAL), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'after-refusals');
});

test('the refusal says the paragraph must be visible reply text, not thinking', () => {
  assert.ok(REFUSAL.startsWith(`${MARKER} before this question, write your human partner a short context paragraph`));
  assert.match(REFUSAL, /visible text in your reply/);
  assert.match(REFUSAL, /thinking does not reach them/);
});

test('a retry after some other failed result is judged on its own text', () => {
  const e = env();
  write(e, [prompt('fix'), call('a1', 'AskUserQuestion'), result('a1', 'User declined'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('a call the transcript does not hold yet passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'call-not-in-transcript');
});

test('an unreadable transcript passes and logs a hook error', () => {
  const e = env();
  const r = main(payload(e, { transcript_path: join(e.dir, 'missing.jsonl') }), { XDG_CACHE_HOME: e.cache, HOME: e.dir });
  assert.equal(r.stdout, '');
  assert.equal(log(e)[0].reason, 'hook-error');
  assert.match(log(e)[0].detail, /^transcript unreadable/);
});

test('lines that do not parse are skipped', () => {
  const e = env();
  writeFileSync(e.transcript, [JSON.stringify(prompt('fix')), '{not json', JSON.stringify(call('toolu_ask', 'AskUserQuestion'))].join('\n') + '\n');
  assert.ok(denied(run(e)));
});

test('other tools and subagents are silent and unlogged', () => {
  const e = env();
  write(e, [prompt('fix'), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e, { tool_name: 'Bash' }).stdout, '');
  assert.equal(run(e, { agent_id: 'a1' }).stdout, '');
  assert.equal(log(e).length, 0);
});

test('decide never allows explicitly', () => {
  for (const t of [null, { error: 'x' }, { found: false }, { found: true, capped: true }, { found: true, refusals: MAX_REFUSALS }, { found: true, words: MIN_WORDS }, { found: true, words: 0 }]) {
    assert.ok(['allow', 'deny'].includes(decide(t).decision));
  }
  const e = env();
  write(e, [prompt('fix'), said(words(MIN_WORDS)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(!run(e).stdout.includes('"allow"'));
});

test('precedingText reports the cap', () => {
  const t = precedingText([JSON.stringify(call('toolu_ask', 'AskUserQuestion')), null], 'toolu_ask');
  assert.equal(t.found, true); assert.equal(t.capped, true);
  assert.equal(decide(t).reason, 'transcript-capped');
});
