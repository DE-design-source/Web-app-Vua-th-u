import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join, relative, extname } from 'node:path';
import {
  CLAUDE_DIR,
  CLAUDE_REL,
  FE,
  ROOT,
  TOKENS_DART,
  TOKENS_REL,
  loadTokens,
  renderTokens,
} from '../config/build-tokens.mjs';
import { checkDart } from './dart.mjs';

const SKIP = new Set(['node_modules', 'build', 'coverage']);

export function walk(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    if (SKIP.has(e.name) || e.name.startsWith('.')) return [];
    const full = join(dir, e.name);
    return e.isDirectory() ? walk(full) : [full];
  });
}

export function checkFile(full) {
  const rel = relative(ROOT, full);
  if (extname(full) === '.dart') return checkDart(readFileSync(full, 'utf8'), rel);
  return [];
}

// App còn là khung (chỉ có lib/main.dart) thì chưa bắt buộc có file token.
export function checkTokensSync() {
  const started = walk(join(FE, 'lib')).some(
    (f) => f.endsWith('.dart') && f !== join(FE, 'lib/main.dart'),
  );
  if (!started) return [];
  const actual = existsSync(TOKENS_DART)
    ? readFileSync(TOKENS_DART, 'utf8').replaceAll('\r\n', '\n')
    : '';
  if (actual === renderTokens(loadTokens())) return [];
  return [
    {
      file: TOKENS_REL,
      line: 1,
      rule: 'DS-SYNC',
      message: `Lệch với tokens.json. Chạy: node ${CLAUDE_REL}/hooks/config/build-tokens.mjs`,
    },
  ];
}

// Đọc tên gói khai trực tiếp trong pubspec.yaml; trả về [{ kind, name, line }].
export function pubspecDeps(source) {
  const out = [];
  let kind = null;
  let indent = null;
  source.split(/\r?\n/).forEach((row, i) => {
    if (/^\s*(?:#|$)/.test(row)) return;
    const top = row.match(/^(\w+):/);
    if (top) {
      kind = /^(?:dependencies|dev_dependencies|dependency_overrides)$/.test(top[1])
        ? top[1]
        : null;
      indent = null;
      return;
    }
    const m = kind && row.match(/^(\s+)["']?([\w-]+)["']?\s*:/);
    if (!m) return;
    indent ??= m[1].length;
    if (m[1].length === indent) out.push({ kind, name: m[2], line: i + 1 });
  });
  return out;
}

export function checkDeps() {
  const allowed = JSON.parse(
    readFileSync(join(CLAUDE_DIR, 'hooks/config/allowed-deps.json'), 'utf8'),
  );
  const problems = [];
  const add = (file, line, name) =>
    problems.push({
      file,
      line,
      rule: 'DEPS',
      message: `${name} chưa có trong ${CLAUDE_REL}/hooks/config/allowed-deps.json`,
    });
  const pkg = JSON.parse(readFileSync(join(CLAUDE_DIR, 'hooks/package.json'), 'utf8'));
  for (const kind of ['dependencies', 'devDependencies', 'optionalDependencies'])
    for (const name of Object.keys(pkg[kind] ?? {}))
      if (!(allowed.hooks[kind] ?? []).includes(name))
        add(`${CLAUDE_REL}/hooks/package.json`, 1, name);
  for (const { kind, name, line } of pubspecDeps(readFileSync(join(FE, 'pubspec.yaml'), 'utf8')))
    if (!(allowed.app[kind] ?? []).includes(name)) add('fe/pubspec.yaml', line, name);
  return problems;
}

export function checkAll() {
  return [
    ...checkTokensSync(),
    ...checkDeps(),
    ...walk(join(FE, 'lib')).flatMap((f) => checkFile(f)),
  ];
}

export const format = (p) => `${p.file}:${p.line}  [${p.rule}] ${p.message}`;
