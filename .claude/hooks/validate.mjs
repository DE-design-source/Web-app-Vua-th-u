// Cổng kiểm tra duy nhất. --quick: bỏ bước build. --format: tự định dạng.
// FE (Flutter) luôn kiểm tra; BE là backend Vua Thầu dùng chung, kiểm tra khi có thư mục.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { BE, BE_REL, CLAUDE_DIR, CLAUDE_REL, FE, ROOT } from './config/build-tokens.mjs';
import { walk } from './guards/lib.mjs';

const quick = process.argv.includes('--quick');
const fix = process.argv.includes('--format');
const hooks = join(CLAUDE_DIR, 'hooks');
const node = (...args) => [process.execPath, args];
const dartDirs = ['lib', 'test', 'integration_test'].filter((d) => existsSync(join(FE, d)));
const dartFormat = fix ? [] : ['--output=none', '--set-exit-if-changed'];
const steps = [
  ['Guard: Design System · kiến trúc · deps', ...node(join(hooks, 'guards/run.mjs'))],
  ['Guard: Git Diff', ...node(join(hooks, 'guards/git-diff.mjs'))],
  ['Test của guard', ...node('--test', `${CLAUDE_REL}/hooks/guards/tests/*.test.mjs`)],
  [
    'Format .claude (Prettier)',
    ...node(
      join(hooks, 'node_modules/prettier/bin/prettier.cjs'),
      fix ? '--write' : '--check',
      '--config',
      join(hooks, 'prettier.json'),
      `${CLAUDE_REL}/**/*.{json,mjs,yml}`,
      '!**/package-lock.json',
    ),
  ],
  ['FE: dart format', 'dart', ['format', ...dartFormat, ...dartDirs], FE],
  ['FE: flutter analyze', 'flutter', ['analyze'], FE],
  ['FE: flutter test', 'flutter', ['test'], FE],
  ...(quick ? [] : [['FE: build APK debug', 'flutter', ['build', 'apk', '--debug'], FE]]),
];
const beSteps = [
  ['BE: gofmt', 'gofmt', [fix ? '-w' : '-l', '.'], BE, (out) => out.trim() === ''],
  ['BE: go vet', 'go', ['vet', './...'], BE],
  ['BE: go test', 'go', ['test', ...(quick ? ['./internal/...'] : ['./...'])], BE],
  ...(quick ? [] : [['BE: go build', 'go', ['build', './...'], BE]]),
];
// Có file Go mà thiếu go.mod thì vẫn chạy để báo lỗi, không âm thầm bỏ qua.
if (existsSync(join(BE, 'go.mod')) || walk(BE).some((f) => f.endsWith('.go')))
  steps.push(...beSteps);
else console.log(`• Chưa có ${BE_REL}: chưa chạy các bước Go.`);

const failed = [];
for (const [name, cmd, args, cwd = ROOT, ok] of steps) {
  const started = Date.now();
  // flutter/dart là file .bat trên Windows nên phải chạy qua shell.
  const shell = /^(?:flutter|dart)$/.test(cmd) && process.platform === 'win32';
  const opts = { cwd, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 };
  const r = shell
    ? spawnSync(`${cmd} ${args.join(' ')}`, { ...opts, shell })
    : spawnSync(cmd, args, opts);
  const pass = r.status === 0 && (!ok || ok(r.stdout));
  console.log(`${pass ? '✓' : '✗'} ${name} (${((Date.now() - started) / 1000).toFixed(1)}s)`);
  if (!pass) {
    failed.push(name);
    const out = `${r.stdout ?? ''}${r.stderr ?? ''}${r.error?.message ?? ''}`;
    console.log(out.trim().replace(/^/gm, '    '));
  }
}
console.log(
  failed.length
    ? `\nTHẤT BẠI: ${failed.join(', ')}`
    : `\nĐẠT: ${steps.length}/${steps.length} bước.`,
);
process.exit(failed.length ? 1 : 0);
