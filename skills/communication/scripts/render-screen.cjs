#!/usr/bin/env node
'use strict';
// Writes one browser-companion screen for communication's `show`:
//
//   render-screen.cjs diff  <unified diff file> <out file>
//   render-screen.cjs image <file name in the screen directory> <out file>
//   render-screen.cjs page  <html file> <out file>
//
// The output is a content fragment, which the companion server wraps in its
// frame. Everything taken from the input is HTML-escaped. A page goes in an
// iframe whose sandbox grants nothing (no allow-scripts, no
// allow-same-origin), as srcdoc text because the server refuses to be framed
// (frame-ancestors 'none'): the page runs no script, has an opaque origin and
// cannot reach the companion's WebSocket to forge a choice event.
const fs = require('fs');
const path = require('path');

function esc(s) {
  return String(s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

// parseDiff: git's unified diff text -> one entry per file. A hunk body is
// read by the line counts in its @@ header, so a removed line whose own text
// starts with "--" is never taken for a file header.
function parseDiff(text) {
  const files = [];
  let f = null;
  let oldNo = 0; let newNo = 0; let oldLeft = 0; let newLeft = 0;
  let dels = []; let adds = [];
  const flush = () => {
    const n = Math.max(dels.length, adds.length);
    for (let i = 0; i < n; i++) {
      const d = dels[i]; const a = adds[i];
      f.rows.push({ kind: 'change', left: d ? d.text : null, ln: d ? d.no : null, right: a ? a.text : null, rn: a ? a.no : null });
    }
    dels = []; adds = [];
  };
  for (const line of text.split('\n')) {
    if (f && (oldLeft > 0 || newLeft > 0)) {
      const c = line[0]; const body = line.slice(1);
      if (c === ' ') { flush(); f.rows.push({ kind: 'ctx', left: body, ln: oldNo++, right: body, rn: newNo++ }); oldLeft--; newLeft--; }
      else if (c === '-') { dels.push({ text: body, no: oldNo++ }); oldLeft--; }
      else if (c === '+') { adds.push({ text: body, no: newNo++ }); newLeft--; }
      // "\ No newline at end of file" carries no line of either side.
      if (oldLeft <= 0 && newLeft <= 0) flush();
      continue;
    }
    if (line.startsWith('diff --git ')) {
      if (f) flush();
      const m = /^diff --git a\/(.*) b\/(.*)$/.exec(line);
      f = { oldPath: m ? m[1] : '', newPath: m ? m[2] : '', binary: false, oldMode: '', newMode: '', fileMode: '', rows: [] };
      files.push(f);
      continue;
    }
    if (!f) continue;
    let m;
    if ((m = /^rename from (.*)$/.exec(line))) { f.oldPath = m[1]; continue; }
    if ((m = /^rename to (.*)$/.exec(line))) { f.newPath = m[1]; continue; }
    if ((m = /^old mode (\d+)$/.exec(line))) { f.oldMode = m[1]; continue; }
    if ((m = /^new mode (\d+)$/.exec(line))) { f.newMode = m[1]; continue; }
    if ((m = /^((?:new|deleted) file mode \d+)$/.exec(line))) { f.fileMode = m[1]; continue; }
    if ((m = /^--- (?:a\/)?(.*)$/.exec(line))) { if (m[1] !== '/dev/null') f.oldPath = m[1]; continue; }
    if ((m = /^\+\+\+ (?:b\/)?(.*)$/.exec(line))) { if (m[1] !== '/dev/null') f.newPath = m[1]; continue; }
    if (/^Binary files .* differ$/.test(line)) { f.binary = true; continue; }
    if ((m = /^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/.exec(line))) {
      flush();
      oldNo = Number(m[1]); newNo = Number(m[3]);
      oldLeft = m[2] === undefined ? 1 : Number(m[2]);
      newLeft = m[4] === undefined ? 1 : Number(m[4]);
      f.rows.push({ kind: 'hunk', text: line });
    }
  }
  if (f) flush();
  return files;
}

const STYLE = '<style>'
  + 'table.show-diff{border-collapse:collapse;width:100%;table-layout:fixed;font:12px/1.4 ui-monospace,Menlo,monospace}'
  + 'table.show-diff td{padding:0 6px;vertical-align:top;white-space:pre-wrap;word-break:break-all}'
  + 'table.show-diff td.ln{width:3.5em;color:#888;text-align:right}'
  + 'td.del{background:#fdecea}td.add{background:#e6f4ea}td.empty{background:#f4f4f4}'
  + 'tr.show-hunk td{background:#eef3fb;color:#555}'
  + '</style>';

function renderDiff(files) {
  const out = [STYLE, `<h2>Diff: ${files.length} file${files.length === 1 ? '' : 's'}</h2>`];
  for (const f of files) {
    const name = f.oldPath && f.newPath && f.oldPath !== f.newPath ? `${f.oldPath} -> ${f.newPath}` : (f.newPath || f.oldPath);
    out.push(`<h3 class="show-file">${esc(name)}</h3>`);
    if (f.oldMode || f.newMode) out.push(`<p class="show-mode">${esc(`mode ${f.oldMode} -> ${f.newMode}`)}</p>`);
    if (f.fileMode) out.push(`<p class="show-mode">${esc(f.fileMode)}</p>`);
    if (f.binary) { out.push('<p class="show-binary">Binary file, not shown.</p>'); continue; }
    out.push('<table class="show-diff">');
    for (const r of f.rows) {
      if (r.kind === 'hunk') { out.push(`<tr class="show-hunk"><td colspan="4">${esc(r.text)}</td></tr>`); continue; }
      const lc = r.kind === 'ctx' ? 'ctx' : (r.left === null ? 'empty' : 'del');
      const rc = r.kind === 'ctx' ? 'ctx' : (r.right === null ? 'empty' : 'add');
      out.push(`<tr><td class="ln">${r.ln === null ? '' : r.ln}</td><td class="${lc}">${r.left === null ? '' : esc(r.left)}</td>`
        + `<td class="ln">${r.rn === null ? '' : r.rn}</td><td class="${rc}">${r.right === null ? '' : esc(r.right)}</td></tr>`);
    }
    out.push('</table>');
  }
  return `${out.join('\n')}\n`;
}

function main(argv) {
  const [mode, input, outFile] = argv;
  if (!mode || !input || !outFile) {
    process.stderr.write('usage: render-screen.cjs diff|image|page <input> <out file>\n');
    return 2;
  }
  let html;
  if (mode === 'diff') {
    const text = fs.readFileSync(input, 'utf8');
    const files = parseDiff(text);
    // Text with no file this parser reads (a conflict's combined diff, say)
    // would render as an empty page; failing lets show fall through instead.
    if (files.length === 0 && /\S/.test(text)) {
      process.stderr.write('render-screen.cjs: no file found in the diff\n');
      return 1;
    }
    html = renderDiff(files);
  } else if (mode === 'image') {
    html = `<h2>${esc(input)}</h2>\n<img class="show-image" src="/files/${encodeURIComponent(input)}" alt="${esc(input)}" style="max-width:100%;height:auto">\n`;
  } else if (mode === 'page') {
    html = `<h2>${esc(path.basename(input))}</h2>\n<iframe class="show-page" sandbox srcdoc="${esc(fs.readFileSync(input, 'utf8'))}" style="width:100%;height:80vh;border:1px solid #ccc"></iframe>\n`;
  } else {
    process.stderr.write(`render-screen.cjs: unknown mode ${mode}\n`);
    return 2;
  }
  fs.writeFileSync(outFile, html);
  return 0;
}

if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = { esc, parseDiff, renderDiff };
