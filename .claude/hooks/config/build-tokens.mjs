// Sinh fe/lib/core/theme/app_tokens.dart từ tokens.json (nguồn duy nhất).
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, relative } from 'node:path';

export const CLAUDE_DIR = join(dirname(fileURLToPath(import.meta.url)), '../..');

// Gốc dự án chứa .claude/, fe/ (Flutter) và webVuathau/VuaThau/backend/ (backend Vua Thầu dùng chung, Go net/http).
export const ROOT = dirname(CLAUDE_DIR);
export const FE = join(ROOT, 'fe');
export const BE_REL = 'webVuathau/VuaThau/backend';
export const BE = join(ROOT, BE_REL);
export const CLAUDE_REL = relative(ROOT, CLAUDE_DIR).replaceAll('\\', '/');
export const TOKENS_REL = 'fe/lib/core/theme/app_tokens.dart';
export const TOKENS_DART = join(ROOT, TOKENS_REL);

const color = (hex) => {
  const m = hex.match(/^#([0-9A-F]{6})([0-9A-F]{2})?$/i);
  if (!m) throw new Error(`Màu không hợp lệ: ${hex} (dùng #RRGGBB hoặc #RRGGBBAA)`);
  return `Color(0x${((m[2] ?? 'FF') + m[1]).toUpperCase()})`;
};

const list = (entries, render) =>
  Object.entries(entries)
    .map(([name, value]) => render(name, value))
    .join('\n');
const double = (name, value) => `  static const double ${name} = ${value};`;
const doubles = (name, entries) => `abstract final class ${name} {\n${list(entries, double)}\n}\n`;

export function renderTokens(t) {
  const names = Object.keys(t.color);
  const palette = (mode) =>
    `  static const ${mode} = AppColors(\n${list(t.color, (n, v) => `    ${n}: ${color(v[mode])},`)}\n  );`;
  const shadows = list(
    t.shadow,
    (name, s) =>
      `  static const ${name} = BoxShadow(\n    color: ${color(s.color)},\n    offset: Offset(0, ${s.y}),\n    blurRadius: ${s.blur},\n  );`,
  );
  return `// FILE SINH TỰ ĐỘNG từ tokens.json bằng build-tokens.mjs. Không sửa tay.
import 'package:material_ui/material_ui.dart';

final class AppColors {
  const AppColors({
${names.map((n) => `    required this.${n},`).join('\n')}
  });

${palette('light')}

${palette('dark')}

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

${names.map((n) => `  final Color ${n};`).join('\n')}
}

abstract final class AppFont {
  static const String family = '${t.font.family}';
${list(t.font.size, double)}
${list(t.font.weight, (n, w) => `  static const FontWeight ${n} = FontWeight.w${w};`)}
${list(t.font.line, (n, v) => double(`line${n[0].toUpperCase()}${n.slice(1)}`, v))}
}

${doubles('AppSpace', t.space)}
${doubles('AppRadius', t.radius)}
abstract final class AppShadow {
${shadows}
}

${doubles('AppSize', t.size)}
abstract final class AppMotion {
${list(t.motion, (n, ms) => `  static const Duration ${n} = Duration(milliseconds: ${ms});`)}
}
`;
}

export const loadTokens = () =>
  JSON.parse(readFileSync(join(CLAUDE_DIR, 'hooks/config/tokens.json'), 'utf8'));

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  mkdirSync(dirname(TOKENS_DART), { recursive: true });
  writeFileSync(TOKENS_DART, renderTokens(loadTokens()));
  console.log(`Đã sinh ${TOKENS_REL}`);
}
