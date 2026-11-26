#!/usr/bin/env node
'use strict';
// Writes one browser-companion screen for communication's `show`:
//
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

function main(argv) {
  const [mode, input, outFile] = argv;
  if (!mode || !input || !outFile) {
    process.stderr.write('usage: render-screen.cjs image|page <input> <out file>\n');
    return 2;
  }
  let html;
  if (mode === 'image') {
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
module.exports = { esc };
