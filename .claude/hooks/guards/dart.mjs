// Khóa Design System và kiến trúc trong code Dart.
import { posix } from 'node:path';

export const MAX_LINES = 250;
const LAYERS = ['app', 'features', 'shared', 'core'];
const TOKENS = 'lib/core/theme/app_tokens.dart';

const COLOR =
  /\bColor\s*\(|\bColor\.(?:new|from)\w*\(|\b(?:Cupertino)?Colors\.(?!transparent\b)\w+|[cC]olor:\s*(?:const\s+)?\.(?:new|from\w+)\(/g;
const INSETS =
  /(?:\bEdgeInsets(?:Directional)?|(?<=(?:[pP]adding|margin|insets):\s*(?:const\s+)?))\.(?:all|symmetric|only|fromLTRB|fromSTEB)\(([^()]*)\)/g;
const RADIUS = /\b(?:Border)?Radius\.\w+\(([^()]*)\)|[rR]adius:\s*(?:const\s+)?\.\w+\(([^()]*)\)/g;
const GAP = /\bSizedBox\(\s*((?:width|height):\s*[\d.]+)\s*,?\s*\)/g;
const SPACING = /\b(?:spacing|runSpacing|mainAxisSpacing|crossAxisSpacing):\s*([\d.]+)/g;
const FONT =
  /\bfontSize:\s*[\d.]+|\bfontFamily:(?!\s*AppFont\b)|\bFontWeight\.\w+|\bfontWeight:\s*\.\w+/g;
const RAW =
  /\b(?:ElevatedButton|FilledButton|OutlinedButton|TextButton|IconButton|FloatingActionButton|TextField|TextFormField|DropdownButton|DropdownButtonFormField|DropdownMenu|DataTable|Card|AlertDialog|Dialog|SimpleDialog|TextStyle|BoxDecoration)\b|\bshow(?:Dialog|AdaptiveDialog|GeneralDialog|ModalBottomSheet)\b/g;
const RAW_PAGE = /\b(?:Scaffold|AppBar)\b/g;
const IO = /^(?:package:(?:http|dio)\/|dart:io$)/;

const literal = (args) => /(?<![\w.])(?=[\d.]*[1-9])\d*\.?\d+/.test(args ?? '');

// Thay chú thích (và chuỗi nếu blankStrings) bằng khoảng trắng, giữ nguyên số dòng và vị trí.
export function strip(source, blankStrings) {
  let out = '';
  let i = 0;
  const blank = (end) => {
    out += source.slice(i, end).replace(/[^\n]/g, ' ');
    i = end;
  };
  while (i < source.length) {
    if (source.startsWith('//', i)) {
      const end = source.indexOf('\n', i);
      blank(end < 0 ? source.length : end);
    } else if (source.startsWith('/*', i)) {
      let depth = 1;
      let j = i + 2;
      while (j < source.length && depth) {
        if (source.startsWith('/*', j)) [depth, j] = [depth + 1, j + 2];
        else if (source.startsWith('*/', j)) [depth, j] = [depth - 1, j + 2];
        else j++;
      }
      blank(j);
    } else if (source[i] === "'" || source[i] === '"') {
      const raw = source[i - 1] === 'r' && !/\w/.test(source[i - 2] ?? '');
      const triple = source.slice(i, i + 3) === source[i].repeat(3);
      const quote = triple ? source[i].repeat(3) : source[i];
      let j = i + quote.length;
      while (j < source.length && !source.startsWith(quote, j)) {
        if (!triple && source[j] === '\n') break;
        j += !raw && source[j] === '\\' ? 2 : 1;
      }
      const end = Math.min(source.length, j + quote.length);
      if (blankStrings) blank(end);
      else {
        out += source.slice(i, end);
        i = end;
      }
    } else out += source[i++];
  }
  return out;
}

// Trả về [{ uri, index }]; index là vị trí trong source.
export function dartImports(source) {
  return [
    ...strip(source, false).matchAll(/^[ \t]*(?:import|export|part)\s+['"]([^'"]+)['"]/gm),
  ].map((m) => ({ uri: m[1], index: m.index }));
}

// Đổi import của chính app về dạng lib/...; import ngoài trả về null.
function localTarget(uri, path) {
  if (uri.startsWith('package:buildmap/')) return `lib/${uri.slice('package:buildmap/'.length)}`;
  if (/^(?:package|dart):/.test(uri)) return null;
  return posix.join(posix.dirname(path), uri);
}

export function checkDart(source, file) {
  const path = file.replaceAll('\\', '/').replace(/^fe\//, '');
  if (path === TOKENS || /\.(?:g|freezed)\.dart$/.test(path) || !path.startsWith('lib/')) return [];
  const problems = [];
  const add = (index, rule, message) =>
    problems.push({
      file: `fe/${path}`,
      line: source.slice(0, index).split('\n').length,
      rule,
      message,
    });
  const code = strip(source, true);
  const each = (regex, fn) => {
    for (const m of code.matchAll(regex)) fn(m);
  };
  const [, layer, feature] = path.match(/^lib\/([^/]+)\/(?:([^/]+)\/)?/) ?? [];

  if (path !== 'lib/main.dart' && !LAYERS.includes(layer))
    add(0, 'ARCH-ROOT', `lib/ chỉ gồm main.dart, ${LAYERS.join('/, ')}/`);
  const lines = source.trimEnd().split('\n').length;
  if (lines > MAX_LINES) add(0, 'CODE-SIZE', `File ${lines} dòng, tối đa ${MAX_LINES}`);

  for (const { uri, index } of dartImports(source)) {
    if (uri === 'package:flutter/material.dart')
      add(index, 'UI-IMPORT', 'Đã lỗi thời; dùng package:material_ui/material_ui.dart');
    if (IO.test(uri) && !/^lib\/core\/(?:network|storage)\//.test(path))
      add(index, 'ARCH-IO', `${uri} chỉ được dùng trong core/network và core/storage`);
    const [, to, toFeature] = localTarget(uri, path)?.match(/^lib\/([^/]+)\/(?:([^/]+)\/)?/) ?? [];
    if (!LAYERS.includes(layer) || !LAYERS.includes(to)) continue;
    if (LAYERS.indexOf(to) < LAYERS.indexOf(layer))
      add(index, 'ARCH-LAYER', `${layer}/ không được import ${to}/`);
    if (layer === 'features' && to === 'features' && feature !== toFeature)
      add(index, 'ARCH-FEATURE', `Feature "${feature}" không được import feature "${toFeature}"`);
  }

  each(COLOR, (m) =>
    add(m.index, 'DS-COLOR', `Màu viết cứng: ${m[0]}; dùng AppColors.of(context)`),
  );
  each(RADIUS, (m) => {
    if (literal(m[1] ?? m[2])) add(m.index, 'DS-SCALE', `Dùng AppRadius: ${m[0]}`);
  });
  for (const regex of [INSETS, GAP, SPACING])
    each(regex, (m) => {
      if (literal(m[1])) add(m.index, 'DS-SCALE', `Dùng AppSpace: ${m[0]}`);
    });
  each(FONT, (m) => add(m.index, 'DS-FONT', `Dùng AppFont: ${m[0]}`));
  if (layer === 'features' || layer === 'app')
    each(RAW, (m) =>
      add(m.index, 'DS-FEATURE', `Dùng component trong shared/ui, không dùng ${m[0]}`),
    );
  if (layer === 'features')
    each(RAW_PAGE, (m) => add(m.index, 'DS-FEATURE', `Dùng AppPage, không dùng ${m[0]}`));
  return problems;
}
