// Chặn thay đổi file bị khóa, sửa migration cũ và các cách "lách" kiểm tra.
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { CLAUDE_DIR, CLAUDE_REL, ROOT } from '../config/build-tokens.mjs';

const BYPASS =
  /\/\/\s*ignore(?:_for_file)?:|\/\/\s*dart format off|\bskip:\s*(?!false\b)\S|\bsolo:\s*true|@Skip\(|\/\/\s*nolint|\bt\.Skip(?:Now|f)?\(/;
const SECRET =
  /-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----|\bAKIA[0-9A-Z]{16}\b|\bgh[pousr]_[A-Za-z0-9]{36,}|\bsk-(?:ant-)?[A-Za-z0-9_-]{24,}/;

// changes: [{ status, path }], added: [{ path, line, text }]
export function inspect({ changes, added, config, allowGovernance }) {
  const problems = [];
  const add = (file, line, rule, message) => problems.push({ file, line, rule, message });
  const under = (path, list) =>
    list.some((p) => (p.endsWith('/') ? path.startsWith(p) : path === p));
  for (const { status, path } of changes) {
    if (!allowGovernance && under(path, config.locked))
      add(
        path,
        1,
        'LOCKED',
        'File quản trị bị khóa: cần con người duyệt (ALLOW_GOVERNANCE_CHANGE=1)',
      );
    if (status !== 'A' && under(path, config.appendOnly))
      add(path, 1, 'MIGRATION', 'Không sửa/xóa migration đã có; hãy tạo file mới');
    if (/(?:^|\/)\.env(?:\.(?!example$).+)?$/.test(path) && status !== 'D')
      add(path, 1, 'SECRET', 'Không commit file .env');
    if (
      /(?:^|\/)key\.properties$|\.(?:jks|keystore|p12|mobileprovision)$/.test(path) &&
      status !== 'D'
    )
      add(path, 1, 'SECRET', 'Không commit khóa ký ứng dụng');
  }
  for (const { path, line, text } of added) {
    if (SECRET.test(text)) add(path, line, 'SECRET', 'Nghi ngờ lộ khóa bí mật');
    if (
      /^(?:fe\/(?:lib|test|integration_test)|webVuathau\/VuaThau\/backend)\/.*\.(?:dart|go)$/.test(
        path,
      ) &&
      BYPASS.test(text)
    )
      add(path, line, 'BYPASS', `Không được lách kiểm tra: ${text.trim().slice(0, 80)}`);
  }
  return problems;
}

export function parseNameStatus(raw) {
  const parts = raw.split('\0').filter(Boolean);
  const out = [];
  for (let i = 0; i + 1 < parts.length; i += 2)
    out.push({ status: parts[i][0], path: parts[i + 1] });
  return out;
}

export function parseAdded(diff) {
  const out = [];
  let path = null;
  let line = 0;
  let inHunk = false;
  for (const row of diff.split('\n')) {
    if (row.startsWith('diff --git')) inHunk = false;
    else if (!inHunk && row.startsWith('+++ '))
      path = row.startsWith('+++ b/') ? row.slice(6).trimEnd() : null;
    else if (row.startsWith('@@')) {
      inHunk = true;
      line = Number(row.match(/\+(\d+)/)?.[1] ?? 1);
    } else if (inHunk && row.startsWith('+') && path)
      out.push({ path, line: line++, text: row.slice(1) });
  }
  return out;
}

const git = (...args) =>
  execFileSync('git', ['-c', 'core.quotepath=off', ...args], {
    cwd: ROOT,
    encoding: 'utf8',
    maxBuffer: 64 * 1024 * 1024,
    stdio: ['ignore', 'pipe', 'pipe'],
  });

function main() {
  const base = process.argv.find((a) => a.startsWith('--base='))?.slice(7);
  const staged = process.argv.includes('--staged');
  try {
    git('rev-parse', '--verify', 'HEAD');
  } catch {
    console.log('• Chưa có commit đầu tiên nên chưa có mốc so sánh: bỏ qua Git Diff.');
    return 0;
  }
  const range = base ? [`${base}...HEAD`] : staged ? ['--cached'] : ['HEAD'];
  const opts = [
    '--no-renames',
    '--no-ext-diff',
    '--no-color',
    '--src-prefix=a/',
    '--dst-prefix=b/',
  ];
  const changes = parseNameStatus(git('diff', ...opts, '--name-status', '-z', ...range));
  const added = parseAdded(git('diff', ...opts, '--unified=0', ...range));
  if (!base && !staged)
    for (const path of git('ls-files', '--others', '--exclude-standard', '-z')
      .split('\0')
      .filter(Boolean)) {
      changes.push({ status: 'A', path });
      readFileSync(join(ROOT, path), 'utf8')
        .split('\n')
        .forEach((text, i) => added.push({ path, line: i + 1, text }));
    }
  const config = JSON.parse(
    readFileSync(join(CLAUDE_DIR, 'hooks/config/locked-paths.json'), 'utf8'),
  );
  config.locked = config.locked.map((p) => (p === '.claude/' ? `${CLAUDE_REL}/` : p));
  const allowGovernance = process.env.ALLOW_GOVERNANCE_CHANGE === '1';
  const problems = inspect({ changes, added, config, allowGovernance });
  if (!problems.length) {
    console.log('✓ Git Diff hợp lệ.');
    return 0;
  }
  console.error(problems.map((p) => `${p.file}:${p.line}  [${p.rule}] ${p.message}`).join('\n'));
  return 1;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) process.exit(main());
