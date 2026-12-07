// npm install gọi: trỏ git vào git-hooks/. Chưa có kho git thì bỏ qua.
import { spawnSync } from 'node:child_process';
import { CLAUDE_REL, ROOT } from './build-tokens.mjs';

const path = `${CLAUDE_REL}/hooks/git-hooks`;
const r = spawnSync('git', ['config', 'core.hooksPath', path], { cwd: ROOT });
console.log(r.status === 0 ? `git hooks: ${path}` : 'Chưa có kho git: bỏ qua git hooks.');
