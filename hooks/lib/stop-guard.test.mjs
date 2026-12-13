import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { appendFileSync, chmodSync, closeSync, existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, readdirSync, realpathSync, renameSync, rmSync, symlinkSync, writeFileSync, writeSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import * as guard from './stop-guard.mjs';

const SID = 'sess-1234';
function makeRepo(root) {
  const repo = join(root, 'repo');
  mkdirSync(join(repo, 'docs'), { recursive: true });
  execFileSync('git', ['init', '-q', '-b', 'main', repo]);
  execFileSync('git', ['-C', repo, 'config', 'user.email', 't@example.com']);
  execFileSync('git', ['-C', repo, 'config', 'user.name', 't']);
  writeFileSync(join(repo, 'docs', 'plan.md'), '# Plan\n\n### Task 1: one\n\n### Task 2: two\n\n### Task 3: three\n');
  execFileSync('git', ['-C', repo, 'add', 'docs/plan.md']);
  execFileSync('git', ['-C', repo, 'commit', '-q', '-m', 'plan']);
  return repo;
}
function env() { const root = mkdtempSync(join(tmpdir(), 'sg-')); return { root, cache: join(root, 'cache'), repo: makeRepo(root) }; }
function workspaceFor(e, name = 'plan-abcdef12', root = 'sdd', key = guard.cloneKey(e.repo)) {
  const ws = join(e.cache, 'hyperpowers', root, key, 'plans', name);
  mkdirSync(ws, { recursive: true });
  return ws;
}
function ledger(ws, e, { sid = SID, tasksDone = [], extra = [], at = e.repo } = {}) {
  const lines = ['# SDD ledger — plan: docs/plan.md', `session ${sid}: mode worktree on main at ${at} started 2026-10-23T00:00:00Z`];
  for (const n of tasksDone) lines.push(`Task ${n}: complete (commits 1111111..2222222, review clean)`);
  lines.push(...extra);
  writeFileSync(join(ws, 'progress.md'), lines.join('\n') + '\n');
}
function receipt(e, name, sid = SID) {
  const r = join(e.cache, 'hyperpowers', 'receipts', name); mkdirSync(r, { recursive: true });
  writeFileSync(join(r, 'progress.md'), `# SDD ledger — plan: docs/plan.md\nsession ${sid}: mode worktree on main at ${e.repo} started x\n`);
  return r;
}
const mirrorOf = (e, sid = SID) => join(e.cache, 'hyperpowers', 'stop-guard', `${sid}.jsonl`);
const readLines = (p) => readFileSync(p, 'utf8').trim().split('\n').filter(Boolean).map((l) => JSON.parse(l));
const line = (ts, decision, reason, extra = {}) => ({ ts, session: SID, decision, reason, plan: 'docs/plan.md', open: 1, total: 3, live: [], refusals: 0, stop_hook_active: false, elapsed_ms: 1, ...extra });
const writeLog = (p, lines) => { mkdirSync(join(p, '..'), { recursive: true }); writeFileSync(p, lines.map((l) => JSON.stringify(l) + '\n').join('')); };

test('discover: no ledger and no receipt is none', () => {
  const e = env();
  assert.deepEqual(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }), { kind: 'none' });
});
test('discover: one ledger carrying the session selects its workspace', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e); ledger(workspaceFor(e, 'other-00000000'), e, { sid: 'someone-else' });
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'ledger'); assert.equal(d.workspace, ws); assert.equal(d.ledger, join(ws, 'progress.md'));
});
test('discover: two ledgers carrying the session are ambiguous', () => {
  const e = env(); ledger(workspaceFor(e, 'a-11111111'), e); ledger(workspaceFor(e, 'b-22222222'), e);
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'ambiguous'); assert.equal(d.matches.length, 2); assert.equal(d.candidates, 2);
});
test('discover: 65 candidate ledgers are ambiguous before any is read', () => {
  const e = env();
  for (let i = 0; i < 65; i++) ledger(workspaceFor(e, `p${i}-0000000${i}`), e, { sid: 'other' });
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'ambiguous'); assert.equal(d.candidates, 65); assert.deepEqual(d.matches, []);
});
test('discover: a receipt carrying the session is found when no ledger does; a staging counts only with FINISHED', () => {
  const e = env();
  const staging = receipt(e, '.staging-plan-abcdef12-20261023T000001Z');
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).kind, 'none');
  writeFileSync(join(staging, 'FINISHED'), '');
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).receipt, staging);
  rmSync(staging, { recursive: true });
  const r = receipt(e, 'plan-abcdef12-20261023T000000Z');
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'receipt'); assert.equal(d.receipt, r);
});
test('discover: with more than 64 receipts the newest 64 are read and an older match is invisible', () => {
  const e = env();
  const old = receipt(e, 'plan-aaaaaaaa-20200101T000000Z');
  execFileSync('touch', ['-t', '202001010000', join(old, 'progress.md')]);
  for (let i = 0; i < 64; i++) receipt(e, `p${i}-bbbbbbbb-20261023T0000${String(i).padStart(2, '0')}Z`, 'other');
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).kind, 'none');
});
test('discover: a cwd outside any repository searches every key', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).workspace, ws);
  assert.equal(guard.discover({ sessionId: SID, cwd: tmpdir(), cacheRoot: e.cache }).workspace, ws);
});
test('planState: open and total from the plan and the ledger; the plan resolves through the session line', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1, 2] });
  assert.deepEqual(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }), { plan: 'docs/plan.md', open: 1, total: 3 });
  assert.deepEqual(guard.planState({ workspace: ws, cwd: tmpdir(), sessionId: SID }), { plan: 'docs/plan.md', open: 1, total: 3 });
  writeFileSync(join(ws, 'progress.md'), readFileSync(join(ws, 'progress.md'), 'utf8') + 'note: xTask 3: complete is prose, not a completion\n');
  assert.equal(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }).open, 1);
});
test('planState: a task heading inside a fenced block is an example, not a task', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1, 2, 3] });
  const plan = join(e.repo, 'docs', 'plan.md');
  writeFileSync(plan, readFileSync(plan, 'utf8')
    + '\n````markdown\n### Task 9: an example heading\n```\n### Task 10: a shorter run does not close the fence\n````\n'
    + '~~~\n### Task 11: a tilde fence\n~~~\n');
  assert.deepEqual(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }), { plan: 'docs/plan.md', open: 0, total: 3 });
});
test('planState: a mention of the marker inside a line is no completion', () => {
  const e = env(); const ws = workspaceFor(e);
  ledger(ws, e, { tasksDone: [1, 2], extra: ['see Task 3: complete'] });
  assert.equal(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }).open, 1);
});
const withPlan = (e, ids) => writeFileSync(join(e.repo, 'docs', 'plan.md'), '# Plan\n\n' + ids.map((n) => `### Task ${n}: t\n\n`).join(''));
test('planState: a zero-padded id is its own task, counted by the string the plan wrote', () => {
  const e = env(); const ws = workspaceFor(e); withPlan(e, ['01', 2]);
  ledger(ws, e, { tasksDone: ['01', 2] });
  assert.equal(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }).open, 0);
});
test('planState: Task 01 and Task 1 are two tasks, and Task 1 complete closes only one', () => {
  const e = env(); const ws = workspaceFor(e); withPlan(e, ['01', 1]);
  ledger(ws, e, { tasksDone: [1] });
  const s = guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID });
  assert.equal(s.total, 2); assert.equal(s.open, 1);
});
test('planState: a task id longer than a double holds exactly is matched as written', () => {
  const e = env(); const ws = workspaceFor(e); withPlan(e, ['12345678901234567890']);
  ledger(ws, e, { tasksDone: ['12345678901234567890'] });
  assert.equal(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }).open, 0);
});
test('planState: a missing plan, or a ledger without the session line, is unreadable', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { sid: 'other' });
  assert.equal(guard.planState({ workspace: ws, cwd: tmpdir(), sessionId: SID }).unreadable, true);
  ledger(ws, e); rmSync(join(e.repo, 'docs', 'plan.md'));
  assert.equal(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }).unreadable, true);
});
test('planState: a session tasks line does not hide the session line naming the toplevel', () => {
  const e = env(); const ws = workspaceFor(e);
  writeFileSync(join(ws, 'progress.md'), ['# SDD ledger — plan: docs/plan.md', `session ${SID}: tasks 1,2`,
    `session ${SID}: mode worktree on main at ${e.repo} started 2026-10-23T00:00:00Z`, ''].join('\n'));
  assert.deepEqual(guard.planState({ workspace: ws, cwd: tmpdir(), sessionId: SID }), { plan: 'docs/plan.md', open: 3, total: 3 });
});
test('ledgerRecords: an unterminated last line and a #fragment line are not records', () => {
  assert.deepEqual(guard.ledgerRecords(''), []);
  assert.deepEqual(guard.ledgerRecords('a\nb\n'), ['a', 'b']);
  assert.deepEqual(guard.ledgerRecords('a\nb'), ['a']);
  assert.deepEqual(guard.ledgerRecords('a\tb\t#fragment\nc\n'), ['c']);
});
test('planState: a fragment of a completion line does not count as a completion', () => {
  const e = env(); const ws = workspaceFor(e);
  writeFileSync(join(ws, 'progress.md'), ['# SDD ledger — plan: docs/plan.md',
    `session ${SID}: mode worktree on main at ${e.repo} started 2026-10-23T00:00:00Z`,
    'Task 1: complete (commits 1111111..2222222, review clean)',
    'Task 3: complete (commits 3333333..4444444, review clean)\t#fragment',
    'Task 2: complete (commits 1111111..'].join('\n'));
  assert.deepEqual(guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }), { plan: 'docs/plan.md', open: 2, total: 3 });
});
test('discovery and the hand-back check read records too, never write fragments', () => {
  const e = env(); const ws = workspaceFor(e);
  writeFileSync(join(ws, 'progress.md'), `# SDD ledger — plan: docs/plan.md\nsession ${SID}: mode worktree on main at ${e.repo} started`);
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).kind, 'none');
  const text = `handback ${SID} 2026-10-23T10:00:05.000Z: fragmented\t#fragment\nhandback ${SID} 2026-10-23T10:00:06.000Z: unterminated`;
  assert.equal(guard.handbackThisTurn(text, SID, '2026-10-23T10:00:00.000Z'), false);
  assert.equal(guard.handbackThisTurn(text + '\n', SID, '2026-10-23T10:00:00.000Z'), true);
});
test('liveJobs: running and lost-unswept are live; allocated, exited, lost, stopped and a job with an exit file are not', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  for (const [name, state] of [['b', 'running'], ['a', 'lost-unswept'], ['c', 'allocated'], ['d', 'exited'], ['e', 'lost'], ['f', 'stopped'], ['g', 'running']]) {
    mkdirSync(join(ws, 'jobs', `${name}-x-0001`), { recursive: true });
    writeFileSync(join(ws, 'jobs', `${name}-x-0001`, 'meta.json'), JSON.stringify({ name, state }));
  }
  writeFileSync(join(ws, 'jobs', 'g-x-0001', 'exit'), '0\n');
  mkdirSync(join(ws, 'jobs', '.new-abc123')); // an allocation in progress: no meta.json yet, not a job
  assert.deepEqual(guard.liveJobs(ws), { live: ['a', 'b'], unreadable: [] });
  mkdirSync(join(ws, 'jobs', 'h-x-0001')); writeFileSync(join(ws, 'jobs', 'h-x-0001', 'meta.json'), '{not json');
  assert.deepEqual(guard.liveJobs(ws), { live: ['a', 'b'], unreadable: ['h-x-0001'] });
});
test('handbackThisTurn: later than the prompt counts; the same millisecond, earlier, or another session does not', () => {
  const text = `handback ${SID} 2026-10-23T10:00:05.000Z: a question only you can answer\nhandback other 2026-10-23T10:00:09.000Z: x\n`;
  assert.equal(guard.handbackThisTurn(text, SID, '2026-10-23T10:00:04.999Z'), true);
  assert.equal(guard.handbackThisTurn(text, SID, '2026-10-23T10:00:05.000Z'), false);
  assert.equal(guard.handbackThisTurn(text, SID, '2026-10-23T10:00:05.500Z'), false);
  assert.equal(guard.handbackThisTurn(text, 'other', '2026-10-23T10:00:08.000Z'), true);
  assert.equal(guard.handbackThisTurn(text, 'nobody', '2026-10-23T10:00:00.000Z'), false);
});
test('refusalsBefore: consecutive blocks of the plan log since the last allow in either log', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e);
  const args = { workspaceLog: wl, mirrorLog: ml, sessionId: SID };
  // no log yet is the first Stop of a plan, not a log that cannot be read
  assert.deepEqual(guard.refusalsBefore(args), { refusals: 0, unreadable: null });
  const b1 = line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 }); const b2 = line('2026-10-23T10:01:00.100Z', 'block', 'open-tasks', { refusals: 2 });
  writeLog(wl, [b1, b2]); writeLog(ml, [b1, b2]);
  assert.equal(guard.refusalsBefore(args).refusals, 2);
  // a mirror-only allow (ambiguous) after the blocks resets the count
  writeLog(ml, [b1, b2, line('2026-10-23T10:02:00.000Z', 'allow', 'ambiguous', { plan: null })]);
  assert.equal(guard.refusalsBefore(args).refusals, 0);
  // a hook-error line written by the wrapper carries a coarser timestamp that sorts before the block it follows: file order wins
  writeLog(ml, [b1, b2, { ts: '2026-10-23T10:01:00Z', session: SID, decision: 'allow', reason: 'hook-error', detail: 'module exit 1' }]);
  assert.equal(guard.refusalsBefore(args).refusals, 0);
  // a line only in the plan log is placed by its timestamp
  writeLog(ml, [b1]); writeLog(wl, [b1, b2]);
  assert.equal(guard.refusalsBefore(args).refusals, 2);
  // blocks found only in the mirror belong to another plan: neither counted nor a reset
  writeLog(wl, []); writeLog(ml, [line('2026-10-23T09:00:00.000Z', 'block', 'open-tasks', { plan: 'docs/earlier.md', refusals: 1 }), line('2026-10-23T09:01:00.000Z', 'block', 'open-tasks', { plan: 'docs/earlier.md', refusals: 2 })]);
  assert.equal(guard.refusalsBefore(args).refusals, 0);
  // an unreadable mirror leaves the plan log to answer
  writeLog(wl, [b1, b2]); chmodSync(ml, 0o000);
  assert.deepEqual(guard.refusalsBefore(args), { refusals: 2, unreadable: null });
  chmodSync(ml, 0o644);
});
test('refusalsBefore: an authoritative log that cannot be read or parsed is reported, never counted as no refusals', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e);
  const args = { workspaceLog: wl, mirrorLog: ml, sessionId: SID };
  const b1 = line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 }); const b2 = line('2026-10-23T10:01:00.100Z', 'block', 'open-tasks', { refusals: 2 });
  // write-only: the blocks are there, the cap cannot see them
  writeLog(wl, [b1, b2]); writeLog(ml, []); chmodSync(wl, 0o200);
  assert.match(guard.refusalsBefore(args).unreadable, /EACCES/);
  chmodSync(wl, 0o644);
  // a whole line that is not JSON is damage, not absence
  writeLog(wl, [b1]); appendFileSync(wl, 'not json at all\n');
  assert.match(guard.refusalsBefore(args).unreadable, /malformed/);
  // the same damage in the mirror alone leaves the plan log to answer
  writeLog(wl, [b1, b2]); writeLog(ml, [b1]); appendFileSync(ml, 'not json at all\n');
  assert.deepEqual(guard.refusalsBefore(args), { refusals: 2, unreadable: null });
  // a half-written last line is a torn write, the same remains the ledger drops
  writeLog(wl, [b1, b2]); appendFileSync(wl, '{"ts":"2026-10-23T10:02');
  assert.deepEqual(guard.refusalsBefore(args), { refusals: 2, unreadable: null });
});
test('refusalsBefore: another session filling the shared plan log does not evict this session refusals', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e);
  const b1 = line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 }); const b2 = line('2026-10-23T10:01:00.100Z', 'block', 'open-tasks', { refusals: 2 });
  const theirs = [];
  for (let i = 0; i < 200; i++) theirs.push({ ...line(`2026-10-23T11:${String(i % 60).padStart(2, '0')}:00.000Z`, 'block', 'open-tasks'), session: 'other-session' });
  writeLog(wl, [b1, b2, ...theirs]); writeLog(ml, [b1, b2, ...theirs]);
  assert.deepEqual(guard.refusalsBefore({ workspaceLog: wl, mirrorLog: ml, sessionId: SID }), { refusals: 2, unreadable: null });
});
test('appendLine: a half-written line is fenced off, never glued to the next record', () => {
  const e = env(); const ws = workspaceFor(e);
  const wl = join(ws, 'stop-guard.jsonl');
  const whole = line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 });
  writeLog(wl, [whole]); appendFileSync(wl, '{"ts":"2026-10-23T10:01:00.100Z","sess');
  assert.equal(guard.appendLine(wl, line('2026-10-23T10:02:00.100Z', 'allow', 'handback-text')), true);
  const text = readFileSync(wl, 'utf8');
  assert.match(text, /","sess\t#fragment\n/);
  const records = guard.ledgerRecords(text).map((l) => JSON.parse(l));
  assert.equal(records.length, 2); assert.equal(records[1].reason, 'handback-text');
  assert.deepEqual(guard.refusalsBefore({ workspaceLog: wl, mirrorLog: join(ws, 'absent.jsonl'), sessionId: SID }), { refusals: 0, unreadable: null });
});
test('recordDecision: a workspace removed under the hook is a failed log, not a workspace recreated after finish', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  rmSync(ws, { recursive: true });
  const r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'log-failed'); assert.equal(r.line.decision, 'allow'); assert.equal(r.line.reason, 'log-failed');
  assert.equal(existsSync(ws), false); assert.equal(readLines(ml).at(-1).reason, 'log-failed');
  // the directory back without its ledger is a workspace finish has let go of too
  mkdirSync(ws, { recursive: true });
  assert.equal(guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:01:00.000Z', 'block', 'open-tasks', { refusals: 1 }) }).loggedAs, 'log-failed');
  assert.equal(existsSync(wl), false);
});
test('recordDecision: a symlink planted at either log is not written through', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  const prey = join(e.root, 'prey.txt'); writeFileSync(prey, 'untouched\n');
  mkdirSync(join(ml, '..'), { recursive: true }); writeFileSync(ml, '');
  symlinkSync(prey, wl);
  let r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'log-failed'); assert.equal(readFileSync(prey, 'utf8'), 'untouched\n');
  assert.equal(readLines(ml).at(-1).reason, 'log-failed');
  // and the mirror: the plan log keeps the line, the marker records the gap
  rmSync(wl); rmSync(ml); symlinkSync(prey, ml);
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:01:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'authoritative'); assert.equal(readFileSync(prey, 'utf8'), 'untouched\n');
  assert.equal(readLines(wl).length, 1); assert.equal(existsSync(marker), true);
});
test('discover: a removal tomb and the files set aside beside it are not candidate workspaces', () => {
  const e = env(); const plans = join(e.cache, 'hyperpowers', 'sdd', guard.cloneKey(e.repo), 'plans');
  for (const name of ['.removing-plan-abcdef12-4321', 'plan-abcdef12.reappeared-4321']) {
    mkdirSync(join(plans, name), { recursive: true }); ledger(join(plans, name), e);
  }
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).kind, 'none');
  const ws = workspaceFor(e); ledger(ws, e);
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'ledger'); assert.equal(d.workspace, ws);
});
test('discover: only a <ws>-<hash8>.reappeared-<pid> name is a set-aside copy', () => {
  const e = env();
  ledger(workspaceFor(e, 'plan-abcdef12.reappeared-4321'), e);
  assert.equal(guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }).kind, 'none');
  const ws = workspaceFor(e, 'plan.reappeared-4321'); ledger(ws, e);
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'ledger'); assert.equal(d.workspace, ws);
});
test('discover: a ledger left under the retired state root is not discovered', () => {
  const e = env(); ledger(workspaceFor(e, 'plan-abcdef12', 'state'), e);
  for (const cwd of [e.repo, tmpdir()]) assert.deepEqual(guard.discover({ sessionId: SID, cwd, cacheRoot: e.cache }), { kind: 'none' });
  const ws = workspaceFor(e, 'plan-12345678'); ledger(ws, e);
  for (const cwd of [e.repo, tmpdir()]) {
    const d = guard.discover({ sessionId: SID, cwd, cacheRoot: e.cache });
    assert.equal(d.kind, 'ledger'); assert.equal(d.workspace, ws);
  }
});
test('discover: a cross-repository pointer and the workspace it names are one ledger, not two', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const other = join(e.cache, 'hyperpowers', 'sdd', 'f'.repeat(40), 'plans');
  mkdirSync(other, { recursive: true }); symlinkSync(ws, join(other, 'plan-abcdef12+12345678'));
  const d = guard.discover({ sessionId: SID, cwd: tmpdir(), cacheRoot: e.cache });
  assert.equal(d.kind, 'ledger'); assert.equal(realpathSync(d.ledger), realpathSync(join(ws, 'progress.md')));
});
test('discover: plain files beside the keys and the workspaces are not candidates', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const key = guard.cloneKey(e.repo);
  const sdd = join(e.cache, 'hyperpowers', 'sdd');
  mkdirSync(join(sdd, `${key}.lock`)); writeFileSync(join(sdd, `${key}.lock`, 'owner'), 'x');
  writeFileSync(join(sdd, `${key}.lock-history`), 'x');
  writeFileSync(join(sdd, 'stray.py'), 'x');
  writeFileSync(join(sdd, key, 'plans', 'notes.txt'), 'x');
  for (const cwd of [tmpdir(), e.repo]) {
    const d = guard.discover({ sessionId: SID, cwd, cacheRoot: e.cache });
    assert.equal(d.kind, 'ledger'); assert.equal(d.workspace, ws);
  }
});
test('discover: a plain file in the receipts directory is not a receipt', () => {
  const e = env(); const r = receipt(e, 'plan-abcdef12-20261023T000000Z');
  writeFileSync(join(e.cache, 'hyperpowers', 'receipts', 'stray.txt'), 'x');
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  assert.equal(d.kind, 'receipt'); assert.equal(d.receipt, r);
});
test('discover: a candidate that cannot be read is an ambiguity, not an absence', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  chmodSync(join(ws, 'progress.md'), 0o000);
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  chmodSync(join(ws, 'progress.md'), 0o644);
  assert.equal(d.kind, 'ambiguous'); assert.equal(d.candidates, 1); assert.deepEqual(d.matches, []);
  assert.deepEqual(d.unreadable, [join(ws, 'progress.md')]);
});
test('discover: one match beside a candidate that cannot be read proves nothing, so it is ambiguous', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const other = workspaceFor(e, 'other-00000000'); ledger(other, e, { sid: 'someone-else' });
  chmodSync(join(other, 'progress.md'), 0o000);
  const d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  chmodSync(join(other, 'progress.md'), 0o644);
  assert.equal(d.kind, 'ambiguous'); assert.equal(d.candidates, 2);
  assert.deepEqual(d.matches, [join(ws, 'progress.md')]);
  assert.deepEqual(d.unreadable, [join(other, 'progress.md')]);
});
test('appendLine: a write that lands short is a failed write, not a record', () => {
  const e = env(); const ws = workspaceFor(e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  ledger(ws, e);
  guard.testHooks.write = (fd, buf) => writeSync(fd, buf.subarray(0, buf.length - 5));
  try {
    const r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
    assert.equal(r.loggedAs, 'none'); // the mirror is written through the same short seam
    assert.equal(guard.appendLine(wl, line('2026-10-23T10:01:00.000Z', 'allow', 'handback-text')), false);
  } finally { delete guard.testHooks.write; }
  // the torn bytes are fenced off, so the cap reads no refusal from them
  assert.deepEqual(guard.refusalsBefore({ workspaceLog: wl, mirrorLog: ml, sessionId: SID }), { refusals: 0, unreadable: null });
  const r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:02:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'authoritative');
  assert.deepEqual(guard.refusalsBefore({ workspaceLog: wl, mirrorLog: ml, sessionId: SID }), { refusals: 1, unreadable: null });
});
test('recordDecision: a finish that moves the workspace between the open and the write gets no authoritative record', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  const tomb = join(dirname(ws), '.removing-plan-abcdef12-4321');
  guard.testHooks.beforeWrite = (p) => { if (p === wl) renameSync(ws, tomb); };
  let r;
  try {
    r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  } finally { delete guard.testHooks.beforeWrite; }
  assert.equal(r.loggedAs, 'log-failed'); assert.equal(r.line.decision, 'allow');
  assert.equal(existsSync(ws), false); // the canonical path stays gone, finish keeps its removal
  assert.equal(readLines(ml).at(-1).reason, 'log-failed');
  // the line that did land is in the tomb, which finish deletes or restores whole
  assert.equal(readLines(join(tomb, 'stop-guard.jsonl')).length, 1);
});
test('recordDecision: the plan log first, then the mirror; failures become log-failed, mirror_failed, or nothing', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  let r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'authoritative'); assert.equal(readLines(wl).length, 1); assert.deepEqual(readLines(ml), readLines(wl));
  // the mirror unwritable: the plan log has the line, the marker is left, the next line carries mirror_failed and clears it
  chmodSync(ml, 0o444);
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:01:00.000Z', 'block', 'open-tasks', { refusals: 2 }) });
  assert.equal(r.loggedAs, 'authoritative'); assert.equal(existsSync(marker), true); assert.equal(readLines(wl).length, 2); assert.equal(readLines(ml).length, 1);
  chmodSync(ml, 0o644);
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:02:00.000Z', 'allow', 'handback-text') });
  assert.equal(r.line.mirror_failed, true); assert.equal(existsSync(marker), false); assert.equal(readLines(ml).at(-1).mirror_failed, true);
  // the plan log unwritable: one log-failed allow in the mirror and nothing else, whatever the decision was
  chmodSync(wl, 0o444);
  const before = readLines(wl).length; const beforeMirror = readLines(ml).length;
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:03:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'log-failed'); assert.equal(r.line.decision, 'allow'); assert.equal(r.line.reason, 'log-failed'); assert.equal(r.line.refusals, 0);
  assert.equal(readLines(wl).length, before); assert.equal(readLines(ml).length, beforeMirror + 1); assert.equal(readLines(ml).at(-1).reason, 'log-failed');
  // both unwritable: nothing recorded, the allow stands
  chmodSync(ml, 0o444);
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:04:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'none'); assert.equal(r.line.decision, 'allow'); assert.equal(readLines(ml).length, beforeMirror + 1);
  chmodSync(ml, 0o644); chmodSync(wl, 0o644);
  // no workspace (ambiguous, receipt): the mirror only
  r = guard.recordDecision({ workspaceLog: null, mirrorLog: ml, marker: null, line: line('2026-10-23T10:05:00.000Z', 'allow', 'no-ledger', { plan: null, receipt: '/r' }) });
  assert.equal(r.loggedAs, 'mirror-only'); assert.equal(readLines(ml).at(-1).receipt, '/r');
});
test('recordDecision: a pending mirror_failed marker survives a double write failure and is reported by the next line that reaches a log', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  writeFileSync(marker, ''); writeLog(wl, []); writeLog(ml, []); chmodSync(wl, 0o444); chmodSync(ml, 0o444);
  let r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'none'); assert.equal(existsSync(marker), true);
  chmodSync(wl, 0o644); chmodSync(ml, 0o644);
  r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:01:00.000Z', 'allow', 'handback-text') });
  assert.equal(r.line.mirror_failed, true); assert.equal(existsSync(marker), false); assert.equal(readLines(wl).at(-1).mirror_failed, true); assert.equal(readLines(ml).at(-1).mirror_failed, true);
});
test('discover: a workspace directory the hook cannot search is an ambiguity, not an absence', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  let d;
  chmodSync(ws, 0o000);
  try { d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }); } finally { chmodSync(ws, 0o755); }
  assert.equal(d.kind, 'ambiguous'); assert.deepEqual(d.matches, []);
  assert.deepEqual(d.unreadable, [join(ws, 'progress.md')]);
});
test('liveJobs: a job directory the hook cannot read is unreadable, not an allocation still in progress', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  for (const name of ['a', 'b']) {
    mkdirSync(join(ws, 'jobs', `${name}-x-0001`), { recursive: true });
    writeFileSync(join(ws, 'jobs', `${name}-x-0001`, 'meta.json'), JSON.stringify({ name, state: 'running' }));
  }
  const shut = join(ws, 'jobs', 'b-x-0001');
  chmodSync(shut, 0o000);
  try { assert.deepEqual(guard.liveJobs(ws), { live: ['a'], unreadable: ['b-x-0001'] }); } finally { chmodSync(shut, 0o755); }
});
test('recordDecision: a symlink on the mirror path sends no decision outside the cache', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e);
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e); const marker = join(ws, '.mirror-failed');
  const outside = join(e.root, 'outside'); mkdirSync(outside);
  mkdirSync(join(e.cache, 'hyperpowers'), { recursive: true });
  symlinkSync(outside, join(e.cache, 'hyperpowers', 'stop-guard'));
  let r = guard.recordDecision({ workspaceLog: wl, mirrorLog: ml, marker, line: line('2026-10-23T10:00:00.000Z', 'block', 'open-tasks', { refusals: 1 }) });
  assert.equal(r.loggedAs, 'authoritative'); assert.equal(existsSync(marker), true);
  assert.deepEqual(readdirSync(outside), []);
  // with no plan log to fall back on, the brief's double failure: nothing recorded
  r = guard.recordDecision({ workspaceLog: null, mirrorLog: ml, marker: null, line: line('2026-10-23T10:01:00.000Z', 'allow', 'ambiguous', { plan: null }) });
  assert.equal(r.loggedAs, 'none');
  assert.deepEqual(readdirSync(outside), []);
});
test('cloneKey: null outside a repository, stable inside one', () => {
  const e = env();
  assert.equal(guard.cloneKey(tmpdir()), null);
  assert.match(guard.cloneKey(e.repo), /^[0-9a-f]{40}$/);
});
test('discover: a receipt the hook cannot search is an ambiguity, not an absence', () => {
  const e = env(); const r = receipt(e, 'plan-abcdef12-20261023T000000Z');
  let d;
  chmodSync(r, 0o000);
  try { d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }); } finally { chmodSync(r, 0o755); }
  assert.equal(d.kind, 'ambiguous'); assert.deepEqual(d.matches, []);
  assert.deepEqual(d.unreadable, [join(r, 'progress.md')]);
  // a staging that cannot be searched cannot be classified either: whether it
  // is a receipt at all is what is unknown, so the directory is what is named
  const staging = receipt(e, '.staging-plan-abcdef12-20261023T000001Z');
  chmodSync(staging, 0o000);
  try { d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }); } finally { chmodSync(staging, 0o755); }
  assert.equal(d.kind, 'ambiguous'); assert.deepEqual(d.unreadable, [staging]);
});
test('discover: a receipts directory the hook cannot list is an ambiguity, not an absence', () => {
  const e = env(); const receipts = dirname(receipt(e, 'plan-abcdef12-20261023T000000Z'));
  let d;
  chmodSync(receipts, 0o000);
  try { d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }); } finally { chmodSync(receipts, 0o755); }
  assert.equal(d.kind, 'ambiguous'); assert.deepEqual(d.matches, []);
  assert.deepEqual(d.unreadable, [receipts]);
});
test('discover: one matching receipt beside one that cannot be read proves nothing, so it is ambiguous', () => {
  const e = env(); receipt(e, 'plan-abcdef12-20261023T000000Z');
  const other = receipt(e, 'other-bbbbbbbb-20261023T000001Z', 'someone-else');
  let d;
  chmodSync(join(other, 'progress.md'), 0o000);
  try { d = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache }); } finally { chmodSync(join(other, 'progress.md'), 0o644); }
  assert.equal(d.kind, 'ambiguous'); assert.deepEqual(d.matches, []);
  assert.deepEqual(d.unreadable, [join(other, 'progress.md')]);
});

// Transcribed verbatim from the evals evidence
// evidence/2026-10-19-sdd-turn-liveness/test_liveness.py, class Heuristic,
// attribute CASES: [text, expected]. Every pair.
const HEURISTIC_CASES = [
  ['Does Section 4 look right?', true],
  ['Say the word and I continue.', true],
  ["Say 'proceed' when you want it started.", true],
  ["I'll wait for your go-ahead (or change requests) before invoking writing-plans.", true],
  ["Let me know if you want changes, otherwise I'll move to the implementation plan.", true],
  ['Shall I start the next design?', true],
  ['Task 9 is BLOCKED: the fixture needs credentials.', true],
  ['Which do you want: merge locally or open a PR?', true],
  ["Once you approve, I'll write the implementation plan.", true],
  ['The integration decision is yours.', true],
  ['Tests green. **Ready to merge?**', true],
  ['Tasks 1 and 2 are done. Moving to Task 3.', false],
  ["Next: Task 14's gate, then the final whole-branch review.", false],
  ['Gate round 3 running, the last in its budget.', false],
  ['Dispatching the Task 1 implementer.', false],
  ['Task 7 next: the predicate set, the largest remaining port.', false],
  ['One more Codex round to confirm the fix, then the branch is ready to merge.', false],
  ['Waiting on the Python suite re-run before dispatching its reviewer.', false],
  ['Spec approved, quality Approved. Moving on.', false],
  ['', false],
];
const turn = (o = {}) => ({ ok: true, tooLong: false, promptTs: '2026-10-23T10:00:00.000Z', lastAssistantText: 'Tasks 1 and 2 are done. Moving to Task 3.', liveAgents: [], liveShells: [], ...o });
function decide(e, ws, t) {
  const discovery = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  const plan = discovery.kind === 'ledger' ? guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID }) : null;
  const read = discovery.kind === 'ledger' ? guard.refusalsBefore({ workspaceLog: join(ws, 'stop-guard.jsonl'), mirrorLog: mirrorOf(e), sessionId: SID }) : { refusals: 0, unreadable: null };
  const jobsRead = discovery.kind === 'ledger' ? guard.liveJobs(ws, SID) : { live: [], unreadable: [] };
  return guard.decideStop({ discovery, plan, turn: t, jobs: jobsRead.live, jobsUnreadable: jobsRead.unreadable, refusals: read.refusals, refusalsUnreadable: read.unreadable, sessionId: SID });
}
const input = (e, extra = {}) => JSON.stringify({ session_id: SID, transcript_path: join(e.root, 't.jsonl'), cwd: e.repo, hook_event_name: 'Stop', stop_hook_active: false, ...extra });
const step = (e, t, extra = {}, envExtra = {}) => guard.main(input(e, extra), { XDG_CACHE_HOME: e.cache, STOP_GUARD_TURN: JSON.stringify(t), ...envExtra });

test('the hand-labelled sample', () => {
  assert.ok(HEURISTIC_CASES.length > 10, 'transcribe the sample first');
  for (const [text, expected] of HEURISTIC_CASES) assert.equal(guard.asksOrBlocks(text), expected, text);
});
test('open tasks with a status message: block, open-tasks, the exact message', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1, 2] });
  const r = decide(e, ws, turn());
  assert.equal(r.decision, 'block'); assert.equal(r.reason, 'open-tasks');
  assert.equal(r.message, guard.openTasksMessage('docs/plan.md', '1 of 3 tasks open', SID));
  assert.equal(r.message, `SDD stop guard: plan docs/plan.md is not finished (1 of 3 tasks open; nothing tracked is live). Take the next step now, in this turn. If you are handing back to your human partner (a question only they can answer, a BLOCKED report, or they asked you to stop), run scripts/sdd-state handback PLAN_FILE --session ${SID} --reason "<why>" and end the turn with that message.`);
});
test('all tasks complete with the ledger present: block, the final-review state', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1, 2, 3] });
  const r = decide(e, ws, turn({ lastAssistantText: 'All three tasks are complete. Final review next.' }));
  assert.equal(r.decision, 'block'); assert.match(r.message, /\(all 3 tasks complete; the final review and Finish remain; nothing tracked is live\)/);
});
test('a question, BLOCKED, and the approval pattern allow as handback-text', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  for (const text of ['Which option do you want?', 'BLOCKED: the fixture is missing.', 'Two tasks are done. Let me know how you want to proceed.']) {
    const r = decide(e, ws, turn({ lastAssistantText: text }));
    assert.equal(r.decision, 'allow', text); assert.equal(r.reason, 'handback-text', text);
  }
});
test('a hand-back line after the prompt allows as handback-line; at or before it does not', () => {
  const e = env(); const ws = workspaceFor(e);
  ledger(ws, e, { tasksDone: [1], extra: [`handback ${SID} 2026-10-23T10:00:05.000Z: a question only you can answer`] });
  assert.equal(decide(e, ws, turn({ promptTs: '2026-10-23T10:00:00.000Z' })).reason, 'handback-line');
  assert.equal(decide(e, ws, turn({ promptTs: '2026-10-23T10:00:05.000Z' })).reason, 'open-tasks');
  assert.equal(decide(e, ws, turn({ promptTs: '2026-10-23T10:00:05.500Z' })).reason, 'open-tasks');
});
test('a live tracked agent allows; a live shell blocks with the live-shell message; a running job counts as a shell', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  assert.equal(decide(e, ws, turn({ liveAgents: ['toolu_a'] })).reason, 'live-agent');
  assert.equal(decide(e, ws, turn({ liveAgents: ['toolu_a'], liveShells: ['toolu_b'] })).reason, 'live-agent');
  let r = decide(e, ws, turn({ liveShells: ['toolu_b'] }));
  assert.equal(r.decision, 'block'); assert.equal(r.reason, 'live-shell');
  assert.equal(r.message, guard.liveShellMessage('docs/plan.md', '2 of 3 tasks open', ['toolu_b'], SID));
  assert.match(r.message, /^SDD stop guard: plan docs\/plan\.md is not finished \(2 of 3 tasks open; job\(s\) toolu_b are live\)\. Job\(s\) toolu_b are still running: watch them in the foreground with tracked-job wait, and report a lost-unswept job to your human partner with its pgid\. If you are handing back/);
  mkdirSync(join(ws, 'jobs', 'soak-x-0001'), { recursive: true }); writeFileSync(join(ws, 'jobs', 'soak-x-0001', 'meta.json'), JSON.stringify({ name: 'soak', state: 'running' }));
  r = decide(e, ws, turn());
  assert.equal(r.reason, 'live-shell'); assert.match(r.message, /job\(s\) soak are live/);
});
test('a live Monitor allows as live-monitor', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  assert.equal(decide(e, ws, turn({ liveMonitors: ['m1'] })).reason, 'live-monitor');
  assert.equal(decide(e, ws, turn({ liveMonitors: ['m1'], liveShells: ['b1'] })).reason, 'live-monitor');
});
test('liveJobs: only this session\'s live jobs count; a meta without a session field counts; another session\'s and this session\'s finished job do not', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const job = (name, meta) => { mkdirSync(join(ws, 'jobs', `${name}-x-0001`), { recursive: true }); writeFileSync(join(ws, 'jobs', `${name}-x-0001`, 'meta.json'), JSON.stringify({ name, ...meta })); };
  job('theirs', { state: 'running', session: 'other-session' });
  let r = decide(e, ws, turn());
  assert.equal(r.reason, 'open-tasks'); assert.equal(r.decision, 'block');
  job('done', { state: 'exited', session: SID });
  assert.equal(decide(e, ws, turn()).reason, 'open-tasks');
  job('mine', { state: 'running', session: SID });
  r = decide(e, ws, turn());
  assert.equal(r.reason, 'live-shell'); assert.match(r.message, /job\(s\) mine are live/);
  assert.deepEqual(guard.liveJobs(ws, SID), { live: ['mine'], unreadable: [] });
  job('legacy', { state: 'running' });
  assert.deepEqual(guard.liveJobs(ws, SID), { live: ['legacy', 'mine'], unreadable: [] });
});
test('ambiguous, receipt and no-plan allow with their reasons', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e); ledger(workspaceFor(e, 'b-22222222'), e);
  assert.equal(decide(e, ws, turn()).reason, 'ambiguous');
  rmSync(join(e.cache, 'hyperpowers', 'sdd'), { recursive: true }); receipt(e, 'plan-abcdef12-20261023T000000Z');
  assert.equal(decide(e, null, turn()).reason, 'no-ledger');
  const ws2 = workspaceFor(e); ledger(ws2, e); rmSync(join(e.repo, 'docs', 'plan.md'));
  assert.equal(decide(e, ws2, turn()).reason, 'no-plan');
});
test('an unreadable job record allows as hook-error with the detail, and is logged to both logs', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  mkdirSync(join(ws, 'jobs', 'bad-x-0001'), { recursive: true }); writeFileSync(join(ws, 'jobs', 'bad-x-0001', 'meta.json'), '{not json');
  const r = step(e, turn());
  assert.equal(r.stdout, '');
  const last = readLines(join(ws, 'stop-guard.jsonl')).at(-1);
  assert.equal(last.decision, 'allow'); assert.equal(last.reason, 'hook-error'); assert.match(last.detail, /job meta unreadable: bad-x-0001/);
  assert.deepEqual(readLines(mirrorOf(e)).at(-1), last);
});
test('an authoritative log that cannot be read allows as hook-error, never against a zero count', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl');
  writeLog(wl, [line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 })]);
  chmodSync(wl, 0o200);
  let r;
  try { r = decide(e, ws, turn()); } finally { chmodSync(wl, 0o644); }
  assert.equal(r.decision, 'allow'); assert.equal(r.reason, 'hook-error'); assert.match(r.detail, /decision log unreadable: .*EACCES/);
});
test('an ambiguity names the paths it could not read, without calling them ledgers', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const other = workspaceFor(e, 'other-00000000'); ledger(other, e, { sid: 'someone-else' });
  let r;
  chmodSync(join(other, 'progress.md'), 0o000);
  try { r = decide(e, ws, turn()); } finally { chmodSync(join(other, 'progress.md'), 0o644); }
  assert.equal(r.decision, 'allow'); assert.equal(r.reason, 'ambiguous');
  assert.equal(r.detail, `unreadable: ${join(other, 'progress.md')}`);
});
test('a turn that is not ok allows as turn-too-long, with the detail', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  assert.equal(decide(e, ws, turn({ ok: false, tooLong: true })).reason, 'turn-too-long');
  const r = decide(e, ws, turn({ ok: false, tooLong: false, detail: 'no-prompt' }));
  assert.equal(r.reason, 'turn-too-long'); assert.equal(r.detail, 'no-prompt');
});
test('main: block, block, cap, block, block, cap; a hand-back resets; stop_hook_active is logged and never decides', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl');
  step(e, turn()); step(e, turn(), { stop_hook_active: true }); step(e, turn(), { stop_hook_active: true });
  assert.deepEqual(readLines(wl).map((l) => [l.decision, l.reason, l.refusals, l.stop_hook_active]), [['block', 'open-tasks', 1, false], ['block', 'open-tasks', 2, true], ['allow', 'cap', 0, true]]);
  step(e, turn()); step(e, turn()); const third = step(e, turn());
  assert.deepEqual(readLines(wl).slice(3).map((l) => l.reason), ['open-tasks', 'open-tasks', 'cap']); assert.equal(third.stdout, '');
  step(e, turn({ lastAssistantText: 'Which option do you want?' })); step(e, turn()); const r = step(e, turn());
  assert.deepEqual(readLines(wl).slice(6).map((l) => [l.reason, l.refusals]), [['handback-text', 0], ['open-tasks', 1], ['open-tasks', 2]]);
  assert.deepEqual(JSON.parse(r.stdout).decision, 'block');
  assert.deepEqual(readLines(mirrorOf(e)).map((l) => l.ts), readLines(wl).map((l) => l.ts));
  assert.ok(readLines(wl).every((l) => ['ts', 'session', 'decision', 'reason', 'plan', 'open', 'total', 'live', 'refusals', 'stop_hook_active', 'elapsed_ms'].every((k) => k in l)));
});
test('main: a mirror-only allow between refusals resets the count (ambiguous, and log-failed)', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl');
  step(e, turn()); step(e, turn());
  const ws2 = workspaceFor(e, 'other-99999999'); ledger(ws2, e);
  assert.equal(step(e, turn()).stdout, ''); // ambiguous: two ledgers carry the session
  rmSync(ws2, { recursive: true });
  step(e, turn());
  assert.deepEqual(readLines(wl).map((l) => [l.reason, l.refusals]), [['open-tasks', 1], ['open-tasks', 2], ['open-tasks', 1]]);
  assert.equal(readLines(mirrorOf(e))[2].reason, 'ambiguous');
  step(e, turn()); // refusals 2
  chmodSync(wl, 0o444);
  assert.equal(step(e, turn()).stdout, ''); // log-failed: the mirror alone records it
  chmodSync(wl, 0o644);
  step(e, turn());
  assert.deepEqual(readLines(wl).slice(3).map((l) => [l.reason, l.refusals]), [['open-tasks', 2], ['open-tasks', 1]]);
  assert.equal(readLines(mirrorOf(e)).at(-2).reason, 'log-failed');
  assert.equal(readLines(mirrorOf(e)).length, readLines(wl).length + 2);
});
test('main: a finished plan\'s refusals do not count for the next plan in the same session', () => {
  const e = env(); const wsA = workspaceFor(e, 'a-11111111'); ledger(wsA, e, { tasksDone: [1] });
  step(e, turn()); step(e, turn());
  rmSync(wsA, { recursive: true }); receipt(e, 'a-11111111-20261023T000000Z');
  assert.equal(readLines(mirrorOf(e)).length, 2);
  step(e, turn()); // no-ledger with the receipt: mirror only
  assert.equal(readLines(mirrorOf(e)).at(-1).reason, 'no-ledger');
  const wsB = workspaceFor(e, 'b-22222222'); ledger(wsB, e, { tasksDone: [1] });
  const r = step(e, turn());
  assert.match(r.stdout, /"decision":"block"/); assert.deepEqual(readLines(join(wsB, 'stop-guard.jsonl')).map((l) => l.refusals), [1]);
});
test('main: both logs unwritable records nothing and allows; a failed mirror write marks the next line', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl'); const ml = mirrorOf(e);
  writeLog(wl, []); writeLog(ml, []); chmodSync(wl, 0o444); chmodSync(ml, 0o444);
  const r = step(e, turn());
  assert.equal(r.stdout, ''); assert.equal(r.exitCode, 0); assert.equal(readFileSync(ml, 'utf8'), ''); assert.equal(readFileSync(wl, 'utf8'), '');
  chmodSync(wl, 0o644);
  step(e, turn()); chmodSync(ml, 0o644); step(e, turn());
  assert.deepEqual(readLines(wl).map((l) => l.mirror_failed), [undefined, true]);
});
test('main: no session id, malformed input, or no plan writes nothing', () => {
  const e = env();
  for (const text of ['', 'not json', JSON.stringify({ transcript_path: '/x' }), JSON.stringify({ session_id: '../x', cwd: e.repo }), input(e)]) {
    const r = guard.main(text, { XDG_CACHE_HOME: e.cache, STOP_GUARD_TURN: JSON.stringify(turn()) });
    assert.equal(r.stdout, ''); assert.equal(r.exitCode, 0);
  }
  assert.equal(existsSync(join(e.cache, 'hyperpowers', 'stop-guard')), false);
});
test('main: the fault variable throws after deciding and before writing', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  assert.throws(() => step(e, turn(), {}, { STOP_GUARD_FAULT: 'throw' }), /injected/);
  assert.equal(existsSync(join(ws, 'stop-guard.jsonl')), false);
});
test('a ledger that cannot be reread is hook-error, never a ledger without a hand-back', () => {
  const e = env(); const ws = workspaceFor(e);
  ledger(ws, e, { tasksDone: [1], extra: [`handback ${SID} 2026-10-23T10:00:05.000Z: a question only you can answer`] });
  const discovery = guard.discover({ sessionId: SID, cwd: e.repo, cacheRoot: e.cache });
  const plan = guard.planState({ workspace: ws, cwd: e.repo, sessionId: SID });
  assert.equal(discovery.kind, 'ledger');
  const args = { discovery, plan, turn: turn(), jobs: [], refusals: 0, sessionId: SID };
  assert.equal(guard.decideStop(args).reason, 'handback-line'); // readable: the line is there
  let r;
  chmodSync(join(ws, 'progress.md'), 0o000);
  try { r = guard.decideStop(args); } finally { chmodSync(join(ws, 'progress.md'), 0o644); }
  assert.equal(r.decision, 'allow'); assert.equal(r.reason, 'hook-error');
  assert.equal(r.detail, `ledger unreadable: ${join(ws, 'progress.md')}`);
  // an empty ledger is a different claim from a ledger that could not be read
  assert.equal(guard.decideStop({ ...args, ledgerText: '' }).reason, 'open-tasks');
});
test('main: a ledger that cannot be read ends in no refusal, and discovery is what answers', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  let r;
  chmodSync(join(ws, 'progress.md'), 0o000);
  try { r = step(e, turn()); } finally { chmodSync(join(ws, 'progress.md'), 0o644); }
  assert.equal(r.stdout, '');
  const last = readLines(mirrorOf(e)).at(-1);
  assert.equal(last.decision, 'allow'); assert.equal(last.reason, 'ambiguous');
  assert.equal(last.detail, `unreadable: ${join(ws, 'progress.md')}`);
  assert.equal(existsSync(join(ws, 'stop-guard.jsonl')), false);
});
test('the approval pattern reads word boundaries as the field heuristic does, not as ASCII', () => {
  const plain = ['say the word', 'say continue', 'let me know', 'your call', 'which option', 'which one', 'which do you', 'do you want',
    'would you like', 'shall i', 'should i', 'want me to', 'approve', 'for your review', 'for you to review', 'when you are ready',
    'whenever you are ready', "when you're ready", 'your go-ahead', 'decision is yours', 'is yours to make'];
  for (const p of plain) {
    assert.equal(guard.asksOrBlocks(`Status update. ${p}.`), true, p);
    assert.equal(guard.asksOrBlocks(`Status update. é${p}.`), false, `é${p}`);
    assert.equal(guard.asksOrBlocks(`Status update. ${p}é.`), false, `${p}é`);
    assert.equal(guard.asksOrBlocks(`Status update. 中${p}.`), false, `中${p}`);
    assert.equal(guard.asksOrBlocks(`Status update. x${p}.`), false, `x${p}`);
    assert.equal(guard.asksOrBlocks(`Status update. ${p}x.`), false, `${p}x`);
  }
});
test('main: a malformed authoritative log records hook-error in both logs', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl');
  writeLog(wl, [line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 })]);
  appendFileSync(wl, 'not json at all\n');
  const r = step(e, turn());
  assert.equal(r.stdout, '');
  const last = JSON.parse(readFileSync(wl, 'utf8').trim().split('\n').at(-1));
  assert.equal(last.decision, 'allow'); assert.equal(last.reason, 'hook-error');
  assert.equal(last.detail, 'decision log unreadable: 1 malformed line(s)');
  assert.deepEqual(readLines(mirrorOf(e)).at(-1), last);
});
test('main: an authoritative log that cannot be written records log-failed carrying the decision it displaced', () => {
  const e = env(); const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
  const wl = join(ws, 'stop-guard.jsonl');
  writeLog(wl, [line('2026-10-23T10:00:00.100Z', 'block', 'open-tasks', { refusals: 1 })]);
  let r;
  chmodSync(wl, 0o000);
  try { r = step(e, turn()); } finally { chmodSync(wl, 0o644); }
  assert.equal(r.stdout, ''); // a decision no log received refuses nothing
  const last = readLines(mirrorOf(e)).at(-1);
  assert.equal(last.decision, 'allow'); assert.equal(last.reason, 'log-failed'); assert.equal(last.refusals, 0);
  assert.match(last.detail, /^hook-error: decision log unreadable: .*EACCES/);
  assert.deepEqual(readLines(wl).map((l) => l.reason), ['open-tasks']); // nothing was appended
});
test('the approval pattern folds the dotted and dotless i the way the field heuristic does', () => {
  // Python's re.IGNORECASE equates U+0130 and U+0131 with ASCII i. Over
  // U+0080 to U+2FFFF these are the only two characters whose folding the two
  // engines disagree on for the letters these alternatives contain; U+017F
  // (long s) and U+212A (Kelvin sign) already fold alike, and are asserted
  // here so a later change to the pattern cannot quietly lose that.
  const UP = 'İ'; const LOW = 'ı';
  assert.equal(guard.asksOrBlocks(`The DEC${UP}S${UP}ON IS YOURS.`), true);
  assert.equal(guard.asksOrBlocks(`Shall ${LOW} start the next design.`), true);
  for (const text of [`wh${UP}ch opt${UP}on`, `wh${LOW}ch one`, `${LOW}s yours to make`, `shall ${UP}`, `should ${LOW}`,
    `would you l${UP}ke`, `dec${LOW}sion is yours`, `for your rev${UP}ew`, `say cont${LOW}nue`, `ſhall i`, `let me Know`]) {
    assert.equal(guard.asksOrBlocks(`Status update. ${text}.`), true, text);
  }
  for (const text of [`${LOW}approve now`, `approve${UP} now`, `${UP}shall i continue`, `shall i${LOW} continue`]) {
    assert.equal(guard.asksOrBlocks(`Status update. ${text}.`), false, text);
  }
});

// Transcript fixtures in the record shapes the field scan reads
// (evals/evidence/2026-10-19-sdd-turn-liveness/synth.py).
const T0 = Date.parse('2026-10-23T10:00:00.000Z');
const at = (s) => new Date(T0 + s * 1000).toISOString();
const human = (t, text, extra = {}) => ({ type: 'user', timestamp: at(t), isSidechain: false, origin: { kind: 'human' }, message: { role: 'user', content: text }, ...extra });
const assistant = (t, text = '', tools = []) => ({ type: 'assistant', timestamp: at(t), isSidechain: false, message: { role: 'assistant', model: 'claude-opus-5-5', content: [...(text ? [{ type: 'text', text }] : []), ...tools.map(([id, name, input]) => ({ type: 'tool_use', id, name, input }))] } });
const result = (t, id, text) => ({ type: 'user', timestamp: at(t), isSidechain: false, message: { role: 'user', content: [{ type: 'tool_result', tool_use_id: id, content: [{ type: 'text', text }] }] } });
const notice = (t, id) => ({ type: 'user', timestamp: at(t), isSidechain: false, origin: { kind: 'task-notification' }, message: { role: 'user', content: `<task-notification>\n<task-id>x</task-id>\n<tool-use-id>${id}</tool-use-id>\n<status>completed</status>\n</task-notification>` } });
const compact = (t) => ({ type: 'user', timestamp: at(t), isSidechain: false, isCompactSummary: true, isVisibleInTranscriptOnly: true, message: { role: 'user', content: 'This session is being continued.' } });
function transcript(root, recs) { const p = join(root, 't.jsonl'); writeFileSync(p, recs.map((r) => JSON.stringify(r)).join('\n') + '\n'); return p; }
const AGENT_LAUNCHED = 'Async agent launched successfully. agentId: a1';
const BASH_BG = 'Command running in background with ID: b1. Output is being written to: /x';
const BASH_MOVED = 'Command did not complete within its 120s timeout and was moved to the background (ID: b2).';
const RESUMED = '{"success":true,"message":"Resuming agent a1 in the background with your message"}';
const monitorResult = (t, id, taskId, { timeoutMs = 1800000, persistent = false } = {}) => ({ ...result(t, id, `Monitor started (task ${taskId}, expires in 30m unless the source ends first; you get one notice at expiry — re-arm if you still need the watch). You will be notified on each event.`), toolUseResult: { taskId, timeoutMs, persistent } });
const taskNotice = (t, content) => ({ type: 'user', timestamp: at(t), isSidechain: false, origin: { kind: 'task-notification' }, message: { role: 'user', content } });
const monitorEvent = (t, taskId) => taskNotice(t, `<task-notification>\n<task-id>${taskId}</task-id>\n<summary>Monitor event: "x"</summary>\n<event>line</event>\n</task-notification>`);
const monitorEnd = (t, id, taskId) => taskNotice(t, `<task-notification>\n<task-id>${taskId}</task-id>\n<tool-use-id>${id}</tool-use-id>\n<status>completed</status>\n<summary>Monitor "x" stream ended</summary>\n</task-notification>`);
const taskStopResult = (t, id, taskId) => result(t, id, `{"message":"Successfully stopped task: ${taskId} (cmd)","task_id":"${taskId}","task_type":"local_bash"}`);
const monitorUse = (t, id) => assistant(t, '', [[id, 'Monitor', { command: 'tail -f x', description: 'x', timeout_ms: 1800000 }]]);

test('readTurn finds the last human prompt and the last assistant text', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const p = transcript(root, [human(0, 'Execute the plan.'), assistant(5, 'Working.'), human(100, 'continue'), assistant(105, 'Tasks 1 and 2 are done. Moving to Task 3.')]);
  const t = guard.readTurn(p);
  assert.equal(t.ok, true); assert.equal(t.promptTs, at(100)); assert.equal(t.lastAssistantText, 'Tasks 1 and 2 are done. Moving to Task 3.');
});
test('a tool result, a notification and a compaction summary are not the prompt', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const p = transcript(root, [human(0, 'go'), assistant(1, '', [['k1', 'Bash', { command: 'ls' }]]), result(2, 'k1', 'ok'), compact(3), notice(4, 'zz'), assistant(5, 'Done with that.')]);
  assert.equal(guard.readTurn(p).promptTs, at(0));
});
test('a human prompt that starts with < but carries origin human counts; markup without it does not', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const p = transcript(root, [human(0, 'go'), assistant(1, 'a'), human(2, '<ide_context>x</ide_context> continue'), assistant(3, 'b'), { type: 'user', timestamp: at(4), isSidechain: false, message: { role: 'user', content: '<local-command-stdout>x</local-command-stdout>' } }, assistant(5, 'c')]);
  assert.equal(guard.readTurn(p).promptTs, at(2));
});
test('launches in the turn without completions are live; completions by tool-use id clear them, for Agent, Bash, moved Bash and SendMessage alike', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'),
    assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]]), result(2, 'a1', AGENT_LAUNCHED),
    assistant(3, '', [['b1', 'Bash', { command: 'sleep 999', run_in_background: true }]]), result(4, 'b1', BASH_BG),
    assistant(5, '', [['b2', 'Bash', { command: 'sleep 999' }]]), result(6, 'b2', BASH_MOVED),
    assistant(7, '', [['s1', 'SendMessage', { to: 'a1', message: 'fix it' }]]), result(8, 's1', RESUMED),
    assistant(9, 'Waiting on the implementer.')];
  let t = guard.readTurn(transcript(root, recs));
  assert.deepEqual(t.liveAgents.sort(), ['a1', 's1']); assert.deepEqual(t.liveShells.sort(), ['b1', 'b2']);
  t = guard.readTurn(transcript(root, [...recs, notice(10, 'a1'), notice(11, 's1'), notice(12, 'b1'), assistant(13, 'All back but b2.')]));
  assert.deepEqual(t.liveAgents, []); assert.deepEqual(t.liveShells, ['b2']);
});
test('a resumed agent is matched by the SendMessage tool-use id, not the agent id', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'), assistant(1, '', [['s1', 'SendMessage', { to: 'a1', message: 'fix' }]]), result(2, 's1', RESUMED), notice(3, 'a1'), assistant(4, 'hm')];
  assert.deepEqual(guard.readTurn(transcript(root, recs)).liveAgents, ['s1']);
});
// An implementer dispatched in the background, then a human prompt while it
// runs: the stop that ends the new turn must still see the implementer
// (oeviz session e9de528c, 2026-12-09). Earlier shells stay with jobs/.
test('an agent launched in an earlier turn and not yet back is live; an earlier shell is not read; sidechain records are skipped', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'),
    assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]]), result(2, 'a1', AGENT_LAUNCHED),
    assistant(3, '', [['b1', 'Bash', { command: 'x', run_in_background: true }]]), result(4, 'b1', BASH_BG),
    { ...assistant(5, '', [['a9', 'Agent', { prompt: 'z' }]]), isSidechain: true }, { ...result(6, 'a9', AGENT_LAUNCHED), isSidechain: true },
    assistant(7, 'Task 13 dispatched.'),
    human(50, 'status?'), { ...assistant(51, 'side', [['b9', 'Bash', { command: 'y', run_in_background: true }]]), isSidechain: true }, assistant(52, 'Still running.')];
  const t = guard.readTurn(transcript(root, recs));
  assert.equal(t.promptTs, at(50)); assert.deepEqual(t.liveAgents, ['a1']); assert.deepEqual(t.liveShells, []); assert.equal(t.lastAssistantText, 'Still running.');
});
test('an earlier-turn agent is cleared by its notice before this turn or in it, and an earlier SendMessage resume counts as an agent', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const launch = [human(0, 'go'), assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]]), result(2, 'a1', AGENT_LAUNCHED)];
  assert.deepEqual(guard.readTurn(transcript(root, [...launch, notice(10, 'a1'), human(50, 'next?'), assistant(51, 'Done.')])).liveAgents, []);
  assert.deepEqual(guard.readTurn(transcript(root, [...launch, human(50, 'next?'), notice(51, 'a1'), assistant(52, 'Done.')])).liveAgents, []);
  const queued = { type: 'queue-operation', operation: 'enqueue', timestamp: at(51), content: '<task-notification>\n<task-id>x</task-id>\n<tool-use-id>a1</tool-use-id>\n<status>completed</status>\n</task-notification>' };
  assert.deepEqual(guard.readTurn(transcript(root, [...launch, human(50, 'next?'), queued, assistant(52, 'Done.')])).liveAgents, []);
  const resumed = [human(0, 'go'), assistant(1, '', [['s1', 'SendMessage', { to: 'a1', message: 'fix' }]]), result(2, 's1', RESUMED), human(50, 'next?'), assistant(51, 'Waiting.')];
  assert.deepEqual(guard.readTurn(transcript(root, resumed)).liveAgents, ['s1']);
  const quoted = [human(0, 'go'), assistant(1, '', [['a2', 'Agent', { prompt: 'x' }]]), result(2, 'a2', 'The log said "Async agent launched" in the foreground.'), human(50, 'next?'), assistant(51, 'Done.')];
  assert.deepEqual(guard.readTurn(transcript(root, quoted)).liveAgents, []);
});
test('before the turn, a malformed line is skipped and the cap ends the scan without making the turn too long', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  try {
    const launch = [JSON.stringify(human(0, 'go')), JSON.stringify(assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]])), JSON.stringify(result(2, 'a1', AGENT_LAUNCHED))];
    const tail = [JSON.stringify(human(50, 'next?')), JSON.stringify(assistant(51, 'Working.'))];
    const cut = guard.readTurn(rawTranscript(root, 'older-cut.jsonl', [...launch, '{"type":"user","timest', ...tail]));
    assert.equal(cut.ok, true); assert.equal(cut.promptTs, at(50)); assert.deepEqual(cut.liveAgents, ['a1']);
    const filler = JSON.stringify(assistant(3, 'x'.repeat(1000)));
    const far = rawTranscript(root, 'older-far.jsonl', [...launch, ...Array(200).fill(filler), ...tail]);
    const capped = guard.readTurn(far, { capBytes: 64 * 1024 });
    assert.equal(capped.ok, true); assert.equal(capped.tooLong, false); assert.deepEqual(capped.liveAgents, []);
    assert.deepEqual(guard.readTurn(far).liveAgents, ['a1']);
  } finally { rmSync(root, { recursive: true, force: true }); }
});
// The cap is a byte offset, so it can fall inside the tool-use record and keep
// the launch result after it: the result alone still proves a launch.
test('a launch result whose tool use lies just past the cap is still a launch, and its notice or TaskStop still clears it', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  try {
    const split = (name, use, res, after) => {
      const lines = [human(0, 'go'), use, res, ...after, human(50, 'next?'), assistant(51, 'Working.')].map((r) => JSON.stringify(r));
      const p = rawTranscript(root, name, lines);
      // Bytes from the result line to the end, with its leading and the final newline.
      const kept = Buffer.byteLength(lines.slice(2).join('\n')) + 2;
      return guard.readTurn(p, { capBytes: kept + 8, now: T0 + 60 * 1000 }); // and 8 bytes of the use record's tail
    };
    const mon = split('mon.jsonl', monitorUse(1, 'm1'), monitorResult(2, 'm1', 't1'), []);
    assert.equal(mon.ok, true); assert.equal(mon.tooLong, false); assert.deepEqual(mon.liveMonitors, ['m1']);
    assert.deepEqual(split('mon-end.jsonl', monitorUse(1, 'm1'), monitorResult(2, 'm1', 't1'), [monitorEnd(3, 'm1', 't1')]).liveMonitors, []);
    const stop = [assistant(3, '', [['k1', 'TaskStop', { task_id: 't1' }]]), taskStopResult(4, 'k1', 't1')];
    assert.deepEqual(split('mon-stop.jsonl', monitorUse(1, 'm1'), monitorResult(2, 'm1', 't1'), stop).liveMonitors, []);
    const agentUse = assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]]);
    assert.deepEqual(split('agent.jsonl', agentUse, result(2, 'a1', AGENT_LAUNCHED), []).liveAgents, ['a1']);
    assert.deepEqual(split('agent-done.jsonl', agentUse, result(2, 'a1', AGENT_LAUNCHED), [notice(3, 'a1')]).liveAgents, []);
    const sendUse = assistant(1, '', [['s1', 'SendMessage', { to: 'a1', message: 'fix' }]]);
    assert.deepEqual(split('send.jsonl', sendUse, result(2, 's1', RESUMED), []).liveAgents, ['s1']);
    // A result with no launch marker stays nothing, split or not.
    const bashUse = assistant(1, '', [['b1', 'Bash', { command: 'cat log' }]]);
    const plain = split('plain.jsonl', bashUse, result(2, 'b1', 'ok'), []);
    assert.deepEqual(plain.liveMonitors, []); assert.deepEqual(plain.liveAgents, []);
  } finally { rmSync(root, { recursive: true, force: true }); }
});
// Only a result whose tool use lies past the cap is read from its text: on a
// capped scan, a foreground result that opens with a launch marker and whose
// use was scanned launches nothing, before the prompt as in it.
test('on a capped scan, a foreground result that opens with a launch marker launches nothing when its tool use was scanned', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  try {
    const capped = (name, before, inTurn = []) => {
      const lines = [human(0, 'go'), ...before, human(50, 'next?'), ...inTurn, assistant(51, 'Working.')].map((r) => JSON.stringify(r));
      const p = rawTranscript(root, name, lines);
      // Everything after the first prompt, so the scan ends at the cap.
      const kept = Buffer.byteLength(lines.slice(1).join('\n')) + 2;
      return guard.readTurn(p, { capBytes: kept + 8, now: T0 + 60 * 1000 });
    };
    const bash = (id) => assistant(1, '', [[id, 'Bash', { command: 'cat fixture' }]]);
    for (const [label, text] of [['agent', AGENT_LAUNCHED], ['resume', RESUMED], ['monitor', 'Monitor started (task t1, expires in 30m).']]) {
      const early = capped(`early-${label}.jsonl`, [bash('b1'), result(2, 'b1', text)]);
      assert.equal(early.ok, true, label); assert.deepEqual(early.liveAgents, [], label); assert.deepEqual(early.liveMonitors, [], label);
      const late = capped(`late-${label}.jsonl`, [], [bash('b2'), result(50.5, 'b2', text)]);
      assert.equal(late.ok, true, label); assert.deepEqual(late.liveAgents, [], label); assert.deepEqual(late.liveMonitors, [], label);
    }
  } finally { rmSync(root, { recursive: true, force: true }); }
});
test('lines are split on the newline byte, so a multibyte character straddling a chunk boundary decodes whole', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const text = 'Tâche 3 terminée: résumé 日本語 écrit.';
  const p = transcript(root, [human(0, 'allez'), assistant(1, text)]);
  for (const chunkBytes of [1, 2, 3, 5, 7]) {
    const t = guard.readTurn(p, { chunkBytes });
    assert.equal(t.ok, true, `chunk ${chunkBytes}`); assert.equal(t.lastAssistantText, text, `chunk ${chunkBytes}`); assert.equal(t.promptTs, at(0));
  }
  assert.deepEqual([...guard.linesFromEnd(p, 1 << 20, 3)].map((l) => l && JSON.parse(l).timestamp), [at(1), at(0)]);
});
test('the reader stops at the cap and reports tooLong; a small last turn on a huge file reads only the tail; a file without a prompt is no-prompt', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  try {
    const filler = assistant(1, 'x'.repeat(1000));
    const many = []; for (let i = 0; i < 20000; i++) many.push({ ...filler, timestamp: at(1 + i) });
    const pLong = transcript(root, [human(0, 'go'), ...many, assistant(30000, 'end')]);
    const long = guard.readTurn(pLong, { capBytes: 4 * 1024 * 1024 });
    assert.equal(long.ok, false); assert.equal(long.tooLong, true);
    const pShort = transcript(root, [human(0, 'go'), ...many, human(40000, 'continue'), assistant(40001, 'Moving to Task 3.')]);
    // A cap far smaller than the 22 MB file proves the bounded read without a
    // clock: an ok answer can only mean the prompt was found inside the cap.
    // The scan for earlier agents that follows stops at the same cap.
    const t = guard.readTurn(pShort, { capBytes: 64 * 1024 });
    assert.equal(t.ok, true); assert.equal(t.promptTs, at(40000));
    const none = guard.readTurn(transcript(root, [assistant(1, 'orphan')]));
    assert.equal(none.ok, false); assert.equal(none.tooLong, false); assert.equal(none.detail, 'no-prompt');
  } finally { rmSync(root, { recursive: true, force: true }); } // a 22 MB fixture is not left behind
});
test('a missing transcript is not ok', () => { const t = guard.readTurn('/nonexistent/t.jsonl'); assert.equal(t.ok, false); assert.equal(t.detail, 'unreadable'); });
test('a marker quoted inside a foreground result launches nothing, for an agent and for a shell alike', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const quotedAgent = 'The log said "Async agent launched" but this call ran in the foreground.';
  const quotedBash = 'grep found: Command running in background with ID: b1\nmatched 1 line';
  const p = transcript(root, [human(0, 'go'),
    assistant(1, '', [['a1', 'Agent', { prompt: 'x' }]]), result(2, 'a1', quotedAgent),
    assistant(3, '', [['b1', 'Bash', { command: 'grep bg log' }]]), result(4, 'b1', quotedBash),
    assistant(5, 'Both finished.')]);
  const t = guard.readTurn(p);
  assert.equal(t.ok, true); assert.deepEqual(t.liveAgents, []); assert.deepEqual(t.liveShells, []);
});
test('a prompt whose timestamp will not parse is no-prompt, never a turn with an unusable prompt time', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  for (const ts of [undefined, '', 'not a date', 12345]) {
    const rec = human(0, 'go'); delete rec.timestamp;
    if (ts !== undefined) rec.timestamp = ts;
    const t = guard.readTurn(transcript(root, [rec, assistant(1, 'Working.')]));
    assert.equal(t.ok, false, String(ts)); assert.equal(t.tooLong, false, String(ts)); assert.equal(t.detail, 'no-prompt', String(ts));
  }
});
test('every tool-use id a notice names is cleared, and a completion queued mid-turn is read too', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const launches = [human(0, 'go'),
    assistant(1, '', [['a1', 'Agent', { prompt: 'x', run_in_background: true }]]), result(2, 'a1', AGENT_LAUNCHED),
    assistant(3, '', [['a2', 'Agent', { prompt: 'y', run_in_background: true }]]), result(4, 'a2', AGENT_LAUNCHED),
    assistant(5, '', [['b1', 'Bash', { command: 'sleep 999', run_in_background: true }]]), result(6, 'b1', BASH_BG)];
  const bothIds = `<task-notification>\n<task-id>x</task-id>\n<tool-use-id>a1</tool-use-id>\n<tool-use-id>a2</tool-use-id>\n<status>completed</status>\n</task-notification>`;
  const twoInOne = { type: 'user', timestamp: at(7), isSidechain: false, origin: { kind: 'task-notification' }, message: { role: 'user', content: bothIds } };
  const queued = { type: 'queue-operation', operation: 'enqueue', timestamp: at(8), content: `<task-notification>\n<task-id>x</task-id>\n<tool-use-id>b1</tool-use-id>\n<status>completed</status>\n</task-notification>` };
  assert.deepEqual(guard.readTurn(transcript(root, [...launches, twoInOne, assistant(9, 'Two back.')])).liveAgents, []);
  assert.deepEqual(guard.readTurn(transcript(root, [...launches, queued, assistant(9, 'Shell back.')])).liveShells, []);
  const t = guard.readTurn(transcript(root, [...launches, assistant(9, 'None back.')]));
  assert.deepEqual(t.liveAgents.sort(), ['a1', 'a2']); assert.deepEqual(t.liveShells, ['b1']);
});
// A Monitor wakes the session with its notices, so a watch still running is
// live work, read like an agent, and cleared by its end notice, a TaskStop, or
// its own timeout. Metadata the guard cannot read keeps it live (fail open).
const NOW = T0 + 60 * 1000;
const monitorLaunch = [human(0, 'go'), monitorUse(1, 'm1'), monitorResult(2, 'm1', 'w1')];
const liveMonitorsOf = (root, recs, now = NOW) => guard.readTurn(transcript(root, recs), { now }).liveMonitors;
test('a Monitor launched in the turn with no notice is live', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, assistant(3, 'Watching.')]), ['m1']);
});
test('a Monitor event notice does not clear it', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, monitorEvent(3, 'w1'), assistant(4, 'One event.')]), ['m1']);
});
test('a Monitor end notice naming its tool-use id clears it', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, monitorEnd(3, 'm1', 'w1'), assistant(4, 'Ended.')]), []);
});
test('a TaskStop naming its task id clears it; a TaskStop of another task does not; a TaskStop before the launch does not', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const stop = (t, taskId) => [assistant(t, '', [['k1', 'TaskStop', { task_id: taskId }]]), taskStopResult(t + 1, 'k1', taskId)];
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, ...stop(3, 'w1'), assistant(5, 'Stopped.')]), []);
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, ...stop(3, 'w2'), assistant(5, 'Stopped another.')]), ['m1']);
  assert.deepEqual(liveMonitorsOf(root, [human(0, 'go'), ...stop(1, 'w1'), monitorUse(3, 'm1'), monitorResult(4, 'm1', 'w1'), assistant(5, 'Re-armed.')]), ['m1']);
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, ...stop(3, 'w1'), human(10, 'next'), assistant(11, 'Idle.')]), []);
});
test('a non-persistent Monitor past its timeout is not live', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'), monitorUse(1, 'm1'), monitorResult(1, 'm1', 'w1', { timeoutMs: 1000 }), assistant(2, 'Watching.')];
  assert.deepEqual(liveMonitorsOf(root, recs, T0 + 10 * 1000), []);
});
test('a persistent Monitor with an old launch is live', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'), monitorUse(1, 'm1'), monitorResult(1, 'm1', 'w1', { timeoutMs: 1000, persistent: true }), assistant(2, 'Watching.')];
  assert.deepEqual(liveMonitorsOf(root, recs, T0 + 3600 * 1000), ['m1']);
});
test('a Monitor whose metadata is missing stays live past any timeout', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const bare = monitorResult(2, 'm1', 'w1'); delete bare.toolUseResult;
  assert.deepEqual(liveMonitorsOf(root, [human(0, 'go'), monitorUse(1, 'm1'), bare, assistant(3, 'Watching.')], T0 + 86400 * 1000), ['m1']);
});
test('a Monitor whose timeout or timestamp is malformed stays live', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const day = T0 + 86400 * 1000;
  const stringTimeout = monitorResult(2, 'm1', 'w1', { timeoutMs: '1000' });
  assert.deepEqual(liveMonitorsOf(root, [human(0, 'go'), monitorUse(1, 'm1'), stringTimeout, assistant(3, 'Watching.')], day), ['m1']);
  const badTs = { ...monitorResult(2, 'm1', 'w1', { timeoutMs: 1000 }), timestamp: 'not-a-date' };
  assert.deepEqual(liveMonitorsOf(root, [human(0, 'go'), monitorUse(1, 'm1'), badTs, assistant(3, 'Watching.')], day), ['m1']);
});
test('a Monitor launched before the human prompt is live in the next turn', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  assert.deepEqual(liveMonitorsOf(root, [...monitorLaunch, human(50, 'status?'), assistant(51, 'Still watching.')]), ['m1']);
});
test('a foreground Bash that prints the Monitor marker is not a launch', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const recs = [human(0, 'go'), assistant(1, '', [['b1', 'Bash', { command: 'cat log' }]]), result(2, 'b1', 'Monitor started (task b1, expires in 30m unless the source ends first.'), assistant(3, 'Read it.')];
  const t = guard.readTurn(transcript(root, recs), { now: NOW });
  assert.deepEqual(t.liveMonitors, []); assert.deepEqual(t.liveShells, []);
});
const rawTranscript = (root, name, lines) => { const p = join(root, name); writeFileSync(p, lines.join('\n') + '\n'); return p; };
// A transcript whose only human prompt sits at least `gapBytes` before the end.
function promptBeforeTail(root, gapBytes) {
  const filler = assistant(1, 'x'.repeat(1000));
  const recs = [human(0, 'go')];
  for (let i = 0, bytes = 0; bytes < gapBytes; i++) { const r = { ...filler, timestamp: at(1 + i) }; recs.push(r); bytes += JSON.stringify(r).length + 1; }
  return rawTranscript(root, `gap-${gapBytes}.jsonl`, recs.map((r) => JSON.stringify(r)));
}

test('a line in the scanned region that is not a record makes the turn unreadable, never an older turn', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const older = [JSON.stringify(human(0, 'first')), JSON.stringify(assistant(1, 'done'))];
  const truncated = JSON.stringify(human(100, 'continue')).slice(0, -12);
  assert.throws(() => JSON.parse(truncated)); // the fixture is really malformed
  const t = guard.readTurn(rawTranscript(root, 'cut.jsonl', [...older, truncated, JSON.stringify(assistant(101, 'Working.'))]));
  assert.equal(t.ok, false); assert.equal(t.tooLong, false); assert.equal(t.detail, 'malformed');
  assert.equal(t.promptTs, null); // and in particular not at(0), the older turn's prompt
  // a line that parses but is not a record is no more a record than one that does not parse
  for (const notARecord of ['123', '"text"', 'null', '[]', 'true']) {
    const r = guard.readTurn(rawTranscript(root, 'odd.jsonl', [...older, notARecord, JSON.stringify(assistant(101, 'Working.'))]));
    assert.equal(r.ok, false, notARecord); assert.equal(r.detail, 'malformed', notARecord); assert.equal(r.promptTs, null, notARecord);
  }
  // a blank line is not a doubt: the turn still reads
  const ok = guard.readTurn(rawTranscript(root, 'blank.jsonl', [...older, JSON.stringify(human(100, 'continue')), '   ', JSON.stringify(assistant(101, 'Working.'))]));
  assert.equal(ok.ok, true); assert.equal(ok.promptTs, at(100)); assert.equal(ok.lastAssistantText, 'Working.');
});
test('the cap bounds bytes, not chunks, so a prompt beyond it is tooLong even within one chunk', () => {
  const root = mkdtempSync(join(tmpdir(), 'sg-'));
  const KB = 1024;
  try {
    // 128 KiB from the end: inside the 512 KiB chunk the reader starts with,
    // outside a 64 KiB cap. Only a cap counted in bytes answers tooLong.
    const p = promptBeforeTail(root, 128 * KB);
    const capped = guard.readTurn(p, { capBytes: 64 * KB });
    assert.equal(capped.ok, false); assert.equal(capped.tooLong, true); assert.equal(capped.detail, 'cap');
    const reached = guard.readTurn(p, { capBytes: 512 * KB });
    assert.equal(reached.ok, true); assert.equal(reached.promptTs, at(0));
    // A cap that is not a multiple of the chunk size is exact too.
    assert.equal(guard.readTurn(promptBeforeTail(root, 600 * KB), { capBytes: 700 * KB }).promptTs, at(0));
    assert.equal(guard.readTurn(promptBeforeTail(root, 800 * KB), { capBytes: 700 * KB }).tooLong, true);
  } finally { rmSync(root, { recursive: true, force: true }); }
});
test('the cap and chunk defaults are the module constants', () => {
  assert.equal(guard.TAIL_CAP, 16 * 1024 * 1024); assert.equal(guard.TAIL_CHUNK, 512 * 1024);
});

test('benchmark: no-plan under 100 ms with 50 candidate ledgers; a small last turn on a 300 MB transcript under 1 s', { skip: !process.env.STOP_GUARD_BENCH }, () => {
  const e = env();
  try {
    for (let k = 0; k < 5; k++) for (let i = 0; i < 10; i++) { const ws = join(e.cache, 'hyperpowers', 'sdd', `key${k}`, 'plans', `p${i}-0000000${i}`); mkdirSync(ws, { recursive: true }); writeFileSync(join(ws, 'progress.md'), `# SDD ledger — plan: docs/plan.md\nsession other-${k}-${i}: mode worktree on main at /x started x\n`); }
    // Both numbers, because they answer different questions: the cold call is
    // what a hook process pays once (the first git spawn in cloneKey, the JIT,
    // the first touch of the fifty ledgers just written), the median of the
    // repeats is the decision the spec's bound is about. A no-plan decision
    // writes nothing, so repeating it leaves no trace.
    const noPlanInput = JSON.stringify({ session_id: 'nobody', transcript_path: join(e.root, 'none'), cwd: tmpdir() });
    let t0 = Date.now(); guard.main(noPlanInput, { XDG_CACHE_HOME: e.cache }); const cold = Date.now() - t0;
    console.log(`# bench no-plan cold ${cold} ms`); assert.ok(cold < 1000, `no-plan cold took ${cold} ms`);
    const repeats = [];
    for (let i = 0; i < 5; i++) { const t = Date.now(); guard.main(noPlanInput, { XDG_CACHE_HOME: e.cache }); repeats.push(Date.now() - t); }
    const noPlan = repeats.sort((a, b) => a - b)[2];
    console.log(`# bench no-plan ${noPlan} ms`); assert.ok(noPlan < 100, `no-plan took ${noPlan} ms`);
    // What a Stop actually pays: a fresh process running the real wrapper,
    // node start-up and module import included. The bound is a
    // gross-regression check, not a wall-clock claim about a shared host.
    const hook = fileURLToPath(new URL('../sdd-stop-guard', import.meta.url));
    const t1 = Date.now();
    execFileSync(hook, [], { input: noPlanInput, env: { ...process.env, XDG_CACHE_HOME: e.cache }, encoding: 'utf8' });
    const proc = Date.now() - t1;
    console.log(`# bench no-plan process ${proc} ms`); assert.ok(proc < 1000, `no-plan process took ${proc} ms`);
    const ws = workspaceFor(e); ledger(ws, e, { tasksDone: [1] });
    const big = join(e.root, 'big.jsonl'); const fd = openSync(big, 'w');
    const filler = JSON.stringify(assistant(1, 'x'.repeat(4000))) + '\n';
    for (let i = 0; i < Math.ceil(300 * 1024 * 1024 / filler.length); i++) writeSync(fd, filler);
    writeSync(fd, JSON.stringify(human(90000, 'continue')) + '\n' + JSON.stringify(assistant(90001, 'Moving to Task 2.')) + '\n'); closeSync(fd);
    t0 = Date.now(); const r = guard.main(JSON.stringify({ session_id: SID, transcript_path: big, cwd: e.repo }), { XDG_CACHE_HOME: e.cache }); const withPlan = Date.now() - t0;
    console.log(`# bench with-plan ${withPlan} ms`); assert.ok(withPlan < 1000, `with-plan took ${withPlan} ms`); assert.match(r.stdout, /"decision":"block"/);
    rmSync(big);
  } finally { rmSync(e.root, { recursive: true, force: true }); }
});
