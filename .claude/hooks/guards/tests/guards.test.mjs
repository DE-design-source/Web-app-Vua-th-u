import test from 'node:test';
import assert from 'node:assert/strict';
import { checkDart, dartImports, strip } from '../dart.mjs';
import { inspect, parseAdded, parseNameStatus } from '../git-diff.mjs';
import { pubspecDeps } from '../lib.mjs';
import { loadTokens, renderTokens } from '../../config/build-tokens.mjs';

const UI = 'fe/lib/shared/ui/app_button.dart';
const PAGE = 'fe/lib/features/project/pages/project_page.dart';
const rules = (src, file = UI) => checkDart(src, file).map((p) => p.rule);
const has = (src, rule, file) => assert.ok(rules(src, file).includes(rule), `${src} → ${rule}`);
const none = (src, file) => assert.deepEqual(rules(src, file), [], src);

test('chặn màu viết cứng', () => {
  for (const v of [
    'Color(0xFF000000)',
    'Color.fromARGB(1, 2, 3, 4)',
    'Colors.red',
    'Colors.grey.shade200',
    'CupertinoColors.systemBlue',
  ])
    has(`final c = ${v};`, 'DS-COLOR');
  has('Icon(i, color: .fromARGB(1, 2, 3, 4))', 'DS-COLOR');
  none('final c = Colors.transparent;');
  none('final c = AppColors.of(context).brand;');
});
test('chặn spacing, bo góc, font viết cứng (kể cả dot shorthand)', () => {
  for (const v of [
    'EdgeInsets.all(12)',
    'const EdgeInsets.symmetric(horizontal: 0.5)',
    'Padding(padding: .all(8))',
    'Container(margin: const .only(top: 4))',
    'BorderRadius.circular(8)',
    'Box(borderRadius: .circular(8))',
    'SizedBox(height: 12)',
    'Column(spacing: 8)',
  ])
    has(v, 'DS-SCALE');
  for (const v of [
    'TextStyle(fontSize: 15)',
    "TextStyle(fontFamily: 'Arial')",
    'TextStyle(fontWeight: FontWeight.w700)',
    'TextStyle(fontWeight: .bold)',
  ])
    has(v, 'DS-FONT');
});
test('cho phép code dùng token', () => {
  none('Padding(padding: const EdgeInsets.all(AppSpace.s4))');
  none('Padding(padding: .only(top: AppSpace.s2, left: 0))');
  none('Box(borderRadius: .circular(AppRadius.md))');
  none('TextStyle(fontSize: AppFont.md, fontFamily: AppFont.family, fontWeight: AppFont.bold)');
  none('Column(spacing: AppSpace.s2, mainAxisAlignment: .center)');
  none('Box(border: .all(width: 1), child: SizedBox(height: AppSpace.s2))');
});
test('bỏ qua chú thích và chuỗi', () => {
  none("// Colors.red\n/* a /* Colors.red */ b */\nfinal s = 'Colors.red // x';");
  assert.equal(strip("a // b\n'\\'' c", true), 'a     \n     c');
  assert.equal(strip("r'\\' c", true), 'r    c');
});
test('báo đúng số dòng', () => {
  assert.equal(checkDart('// a\n\nfinal c = Colors.red;', UI)[0].line, 3);
});
test('feature và app chỉ dùng component chung', () => {
  for (const v of ['FilledButton(', 'TextField(', 'showDialog(', 'TextStyle(', 'Scaffold('])
    has(v, 'DS-FEATURE', PAGE);
  has('AlertDialog(', 'DS-FEATURE', 'fe/lib/app/app.dart');
  none('AppButton(label: a), AppCard(), AppTextField()', PAGE);
  none('FilledButton(onPressed: f)');
});
test('ranh giới kiến trúc', () => {
  const imp = (uri) => `import '${uri}';\n`;
  has(imp('package:buildmap/features/map/map.dart'), 'ARCH-FEATURE', PAGE);
  has(imp('../../map/map.dart'), 'ARCH-FEATURE', PAGE);
  has(imp('package:buildmap/app/app.dart'), 'ARCH-LAYER', PAGE);
  has(imp('package:buildmap/features/map/map.dart'), 'ARCH-LAYER', UI);
  has(imp('../../shared/ui/app_button.dart'), 'ARCH-LAYER', 'fe/lib/core/utils/a.dart');
  has(imp('package:flutter/material.dart'), 'UI-IMPORT');
  has(imp('dart:io'), 'ARCH-IO', PAGE);
  has('', 'ARCH-ROOT', 'fe/lib/widgets/a.dart');
  has('\n'.repeat(250) + 'x', 'CODE-SIZE');
  none(imp('dart:io'), 'fe/lib/core/network/api_client.dart');
  none(imp('package:buildmap/shared/ui/app_button.dart') + imp('../project_model.dart'), PAGE);
  none(imp('package:material_ui/material_ui.dart'), 'fe/lib/main.dart');
  assert.deepEqual(
    dartImports("// import 'a.dart';\nimport 'b.dart';").map((i) => i.uri),
    ['b.dart'],
  );
});
test('sinh token', () => {
  const out = renderTokens(loadTokens());
  assert.match(out, /brand: Color\(0xFF102C5E\)/);
  assert.match(out, /overlay: Color\(0x730B2340\)/);
  assert.throws(() => renderTokens({ ...loadTokens(), color: { a: { light: 'red' } } }));
});
test('đọc dependency trong pubspec', () => {
  const src =
    'name: a\ndependencies:\n  flutter:\n    sdk: flutter\n  # x: 1\n  http: ^1.0.0\n\ndev_dependencies:\n  lints: any\nflutter:\n  uses-material-design: true\n';
  assert.deepEqual(
    pubspecDeps(src).map((d) => `${d.kind}/${d.name}`),
    ['dependencies/flutter', 'dependencies/http', 'dev_dependencies/lints'],
  );
});
test('git diff: khóa file, migration, lách kiểm tra, lộ khóa', () => {
  const config = {
    locked: ['docs/', 'CLAUDE.md'],
    appendOnly: ['webVuathau/VuaThau/backend/migrations/'],
  };
  const run = (changes, added = [], allowGovernance = false) =>
    inspect({ changes, added, config, allowGovernance }).map((p) => p.rule);
  const line = (path, text) => run([], [{ path, line: 1, text }]);
  assert.deepEqual(run([{ status: 'M', path: 'docs/A.md' }]), ['LOCKED']);
  assert.deepEqual(run([{ status: 'M', path: 'docs/A.md' }], [], true), []);
  const migration = 'webVuathau/VuaThau/backend/migrations/1.sql';
  assert.deepEqual(run([{ status: 'M', path: migration }], [], true), ['MIGRATION']);
  assert.deepEqual(run([{ status: 'A', path: migration }]), []);
  assert.deepEqual(run([{ status: 'A', path: '.env' }]), ['SECRET']);
  assert.deepEqual(run([{ status: 'A', path: '.env.example' }]), []);
  assert.deepEqual(run([{ status: 'A', path: 'fe/android/key.properties' }]), ['SECRET']);
  assert.deepEqual(run([{ status: 'A', path: 'fe/android/app/upload.jks' }]), ['SECRET']);
  assert.deepEqual(line('fe/lib/a.dart', '// ignore: avoid_print'), ['BYPASS']);
  assert.deepEqual(line('fe/lib/a.dart', '// ignore_for_file: x'), ['BYPASS']);
  assert.deepEqual(line('fe/test/a_test.dart', "test('x', f, skip: true);"), ['BYPASS']);
  assert.deepEqual(line('fe/test/a_test.dart', "@Skip('x')"), ['BYPASS']);
  assert.deepEqual(line('webVuathau/VuaThau/backend/a_test.go', 't.Skip()'), ['BYPASS']);
  assert.deepEqual(line('webVuathau/VuaThau/backend/a.go', 'x() // nolint'), ['BYPASS']);
  assert.deepEqual(line('fe/lib/a.dart', 'final a = list.skip(1);'), []);
});
test('phân tích git diff', () => {
  assert.deepEqual(parseNameStatus('M\0a b.dart\0A\0c.dart\0'), [
    { status: 'M', path: 'a b.dart' },
    { status: 'A', path: 'c.dart' },
  ]);
  const diff = 'diff --git a/x b/x\n--- a/x\n+++ b/x\n@@ -0,0 +3,2 @@\n+one\n+++ two\n';
  assert.deepEqual(parseAdded(diff), [
    { path: 'x', line: 3, text: 'one' },
    { path: 'x', line: 4, text: '++ two' },
  ]);
});
