// Claude Code gọi sau mỗi lần Edit/Write. Thoát mã 2 => Claude nhận lỗi và phải sửa.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { resolve, relative, isAbsolute } from 'node:path';
import { BE_REL, CLAUDE_REL, ROOT, TOKENS_REL } from './config/build-tokens.mjs';
import { checkFile, checkDeps, checkTokensSync, format } from './guards/lib.mjs';

let input = '';
for await (const chunk of process.stdin) input += chunk;
const target = JSON.parse(input || '{}')?.tool_input?.file_path;
if (!target) process.exit(0);
const full = resolve(target);
const rel = relative(ROOT, full).replaceAll('\\', '/');
if (rel.startsWith('..') || isAbsolute(rel) || !existsSync(full)) process.exit(0);

const errors = [];
if (rel.startsWith('fe/lib/')) errors.push(...checkFile(full).map(format));
if (['fe/pubspec.yaml', `${CLAUDE_REL}/hooks/package.json`].includes(rel))
  errors.push(...checkDeps().map(format));
if (rel === `${CLAUDE_REL}/hooks/config/tokens.json` || rel === TOKENS_REL)
  errors.push(...checkTokensSync().map(format));
if (/^fe\/(?:lib|test|integration_test)\/.*\.dart$/.test(rel)) {
  // dart là file .bat trên Windows nên phải chạy qua shell; chỉ truyền đường dẫn đã lọc ký tự.
  const shell = process.platform === 'win32';
  const safe = /^[\w./-]+$/.test(rel);
  const args = ['format', '--output=none', '--set-exit-if-changed', rel];
  const opts = { cwd: ROOT, encoding: 'utf8' };
  if (!safe) errors.push(`${rel}: tên file Dart chỉ dùng chữ thường, số và dấu gạch dưới`);
  else {
    const r = shell
      ? spawnSync(`dart ${args.join(' ')}`, { ...opts, shell })
      : spawnSync('dart', args, opts);
    if (r.status !== 0) {
      const detail = (r.stderr || r.error?.message || '').trim();
      errors.push(detail || `${rel}: chưa định dạng. Chạy: dart format ${rel}`);
    }
  }
}
if (rel.startsWith(`${BE_REL}/`) && rel.endsWith('.go')) {
  const r = spawnSync('gofmt', ['-l', full], { encoding: 'utf8' });
  if (r.status !== 0) errors.push((r.stderr || r.error?.message || 'gofmt lỗi').trim());
  else if (r.stdout.trim()) errors.push(`${rel}: chưa gofmt. Chạy: gofmt -w ${rel}`);
}
if (errors.length) {
  console.error(`Vi phạm quy tắc dự án, phải sửa trước khi tiếp tục:\n${errors.join('\n')}`);
  process.exit(2);
}
