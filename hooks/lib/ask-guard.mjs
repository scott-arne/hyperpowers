// The asking guard, a PreToolUse hook on Claude Code. It refuses an
// AskUserQuestion call that no chat paragraph came before. Communication's
// "Asking Your Human Partner" rule 2 asks for a short context paragraph in
// chat before the widget; Stage 1 of the 2026-11-19 usability plan measured
// that rule unread at the moment of asking, so the plan's correction to spec
// decision 2 adds this hook. The skill text stays the rule's owner.
//
// The hook refuses or stays silent: a PreToolUse allow would skip the user's
// permission prompt, so no path prints one. Anything it cannot read passes.
// A call is refused at most MAX_REFUSALS times in a row: when the records
// before it are that many of this hook's own refusals with no paragraph since,
// the next attempt passes, so a model that ignores the refusal still reaches
// its human partner. One refusal was too few: a smoke session answered it by
// writing the paragraph in a thinking block and asking again.
import { readFileSync, realpathSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { TAIL_CAP, TAIL_CHUNK, appendLine, linesFromEnd } from './stop-guard.mjs';

// Fewer words than this cannot say what is being decided and give a
// recommendation with its reason.
export const MIN_WORDS = 30;
export const MAX_REFUSALS = 2;
export const MARKER = 'hyperpowers asking guard:';
export const REFUSAL = `${MARKER} before this question, write your human partner a short context paragraph as visible text in your reply; text in your thinking does not reach them. Say what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. When the options lead to different outcomes, add one line per option on what it buys and what it costs, then your recommendation and its reason. Then ask again with the same widget after that paragraph, your recommended option first with its label ending in "(Recommended)".`;
const SILENT = Object.freeze({ stdout: '', exitCode: 0 });

export function screen(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) return null;
  const sessionId = typeof input.session_id === 'string' ? input.session_id : '';
  // One token: the log path is built from it.
  if (!sessionId || /[^A-Za-z0-9._-]/.test(sessionId)) return null;
  if (input.agent_id != null || input.tool_name !== 'AskUserQuestion') return null;
  const id = typeof input.tool_use_id === 'string' ? input.tool_use_id : '';
  const path = typeof input.transcript_path === 'string' ? input.transcript_path : '';
  if (!id || !path) return null;
  return { sessionId, id, path };
}

const countWords = (s) => (typeof s === 'string' ? s.split(/\s+/).filter(Boolean).length : 0);
const textOf = (c) => (typeof c === 'string' ? c : Array.isArray(c) ? c.map((b) => (b?.type === 'text' && typeof b.text === 'string' ? b.text : '')).join(' ') : '');

// From the newest record back: find the assistant record that carries this
// call, then count the words of every text block between it and the user
// record before it (a tool result or a prompt). When that user record is
// this hook's own refusal, keep walking to count refusals in a row, up to
// MAX_REFUSALS; words are counted only after the newest one. Unparseable
// lines, sidechain records and meta records are skipped; thinking blocks are
// not chat.
export function precedingText(linesNewestFirst, id) {
  let found = false; let words = 0; let refusals = 0;
  for (const l of linesNewestFirst) {
    if (l === null) return { found, words, capped: true, refusals };
    if (!l.trim()) continue;
    let rec; try { rec = JSON.parse(l); } catch { continue; }
    if (!rec || typeof rec !== 'object' || Array.isArray(rec) || rec.isSidechain || rec.isMeta) continue;
    const content = Array.isArray(rec.message?.content) ? rec.message.content : [];
    if (rec.type === 'assistant') {
      let blocks = content;
      if (!found) {
        const at = content.findIndex((b) => b?.type === 'tool_use' && b.id === id);
        if (at < 0) continue;
        found = true; blocks = content.slice(0, at);
      }
      if (refusals === 0) for (const b of blocks) if (b?.type === 'text') words += countWords(b.text);
      continue;
    }
    if (rec.type === 'user' && found) {
      const refused = content.some((b) => b?.type === 'tool_result' && textOf(b.content).includes(MARKER));
      if (!refused) return { found, words, capped: false, refusals };
      refusals += 1;
      if (refusals >= MAX_REFUSALS) return { found, words, capped: false, refusals };
    }
  }
  return { found, words, capped: false, refusals };
}

export function decide(t) {
  if (!t || t.error) return { decision: 'allow', reason: 'hook-error', detail: t?.error || 'transcript not read' };
  if (!t.found) return { decision: 'allow', reason: 'call-not-in-transcript' };
  if (t.capped) return { decision: 'allow', reason: 'transcript-capped' };
  if (t.words >= MIN_WORDS) return { decision: 'allow', reason: 'context-sent' };
  if ((t.refusals || 0) >= MAX_REFUSALS) return { decision: 'allow', reason: 'after-refusals' };
  return { decision: 'deny', reason: 'no-context' };
}

export function main(stdinText, env = process.env) {
  let input;
  try { input = JSON.parse(stdinText || '{}'); } catch { return SILENT; }
  const s = screen(input);
  if (!s) return SILENT;
  let t;
  try { t = precedingText(linesFromEnd(s.path, TAIL_CAP, TAIL_CHUNK), s.id); } catch (err) { t = { error: `transcript unreadable: ${err?.code || 'error'}` }; }
  const d = decide(t);
  if (env.ASK_GUARD_FAULT === 'throw') throw new Error('injected fault');
  const cacheRoot = env.XDG_CACHE_HOME || join(env.HOME || '', '.cache');
  const line = { ts: new Date().toISOString(), session: s.sessionId, tool_use_id: s.id, decision: d.decision, reason: d.reason, words: typeof t?.words === 'number' ? t.words : null };
  if (d.detail) line.detail = d.detail;
  // The log is a record, not a condition: a refusal stands when the line
  // could not be written.
  appendLine(join(cacheRoot, 'hyperpowers', 'ask-guard', `${s.sessionId}.jsonl`), line, { mkdirsUnder: cacheRoot });
  if (d.decision !== 'deny') return SILENT;
  return { stdout: JSON.stringify({ hookSpecificOutput: { hookEventName: 'PreToolUse', permissionDecision: 'deny', permissionDecisionReason: REFUSAL } }), exitCode: 0 };
}

// CLI entry, as in dispatch-guard.mjs: the only place that reads stdin and
// writes stdout. An uncaught throw exits 1, which the wrapper turns into a
// hook-error line.
let mainPath = process.argv[1] || '';
try { if (mainPath) mainPath = realpathSync(mainPath); } catch { /* compare the raw path */ }
if (mainPath && import.meta.url === pathToFileURL(mainPath).href) {
  const text = readFileSync(0, 'utf8');
  const r = main(text, process.env);
  if (r.stdout) process.stdout.write(r.stdout + '\n');
  process.exit(r.exitCode);
}
