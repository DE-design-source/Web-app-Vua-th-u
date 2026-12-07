// Claude Code gọi khi chuẩn bị kết thúc lượt. Sai quy tắc => không cho dừng (một lần).
import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { BE_REL, CLAUDE_DIR, CLAUDE_REL, ROOT } from './config/build-tokens.mjs';

let input = '';
for await (const chunk of process.stdin) input += chunk;
if (JSON.parse(input || '{}')?.stop_hook_active) process.exit(0);
const opts = { cwd: ROOT, encoding: 'utf8' };
const watched = ['fe', BE_REL, CLAUDE_REL];
const status = spawnSync('git', ['status', '--porcelain', '--', ...watched], opts);
if (status.status === 0 && !status.stdout.trim()) process.exit(0);
const script = join(CLAUDE_DIR, 'hooks/validate.mjs');
const r = spawnSync(process.execPath, [script, '--quick'], opts);
if (r.status !== 0) {
  console.error(
    `node ${CLAUDE_REL}/hooks/validate.mjs --quick thất bại, chưa được coi là hoàn thành:\n${(r.stdout + r.stderr).slice(-6000)}`,
  );
  process.exit(2);
}
