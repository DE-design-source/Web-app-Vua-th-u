import { checkAll, format } from './lib.mjs';

const problems = checkAll();
if (problems.length) {
  console.error(problems.map(format).join('\n'));
  console.error(`\n✗ ${problems.length} vi phạm quy tắc.`);
  process.exit(1);
}
console.log('✓ Design System, kiến trúc và dependency đều đúng quy tắc.');
