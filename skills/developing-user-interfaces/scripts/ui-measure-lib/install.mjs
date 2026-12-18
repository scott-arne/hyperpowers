// The one-time install into the ui-measure cache. It is the only code in this
// skill that downloads anything, and it runs only after a human agrees.
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { cacheDir, nodeTooOld } from './resolve.mjs';

// Changed only together with a passing tests/ui-measure/ run.
export const PLAYWRIGHT_CORE_VERSION = '1.66.0';

function run(label, command, args, options) {
  const result = spawnSync(command, args, { ...options, encoding: 'utf8' });
  if (result.status === 0) return null;
  const output = `${result.stdout ?? ''}${result.stderr ?? ''}${result.error ? result.error.message : ''}`;
  return `${label} failed:\n${output}`;
}

/** Installs the pinned playwright-core and Chromium into the cache. Returns the exit code. */
export async function install({ env }) {
  if (nodeTooOld(process.versions.node)) {
    console.error(`ui-measure --install needs Node 20 or newer; this is ${process.versions.node}.`);
    return 3;
  }
  const npmCheck = spawnSync('npm', ['--version'], { env, encoding: 'utf8' });
  if (npmCheck.status !== 0) {
    console.error('ui-measure --install needs npm on PATH and found none.');
    return 3;
  }
  const dir = cacheDir(env);
  try {
    mkdirSync(dir, { recursive: true });
    writeFileSync(join(dir, 'package.json'), `${JSON.stringify({
      name: 'ui-measure-cache',
      private: true,
      dependencies: { 'playwright-core': PLAYWRIGHT_CORE_VERSION },
    }, null, 2)}\n`);
  } catch (err) {
    console.error(`ui-measure --install could not prepare the cache ${dir}: ${err.message}`);
    return 2;
  }
  const failure =
    run('npm install', 'npm', ['install', '--no-audit', '--no-fund'], { cwd: dir, env }) ??
    // The Node checked above, not whichever node comes first on PATH.
    run('playwright install chromium', process.execPath,
      ['node_modules/playwright-core/cli.js', 'install', 'chromium'],
      { cwd: dir, env: { ...env, PLAYWRIGHT_BROWSERS_PATH: join(dir, 'browsers') } });
  if (failure) {
    console.error(failure);
    return 2;
  }
  console.log(`installed playwright-core ${PLAYWRIGHT_CORE_VERSION}`);
  console.log(`browsers=${join(dir, 'browsers')}`);
  return 0;
}
