# Khung Vibe Coding cho BuildMap

FE: Flutter. BE: backend Vua Thầu dùng chung (`webVuathau/VuaThau/backend/`, Go net/http + PostgreSQL).

```
buildmap/
├─ .claude/            vibe coding, áp dụng cho fe/ và phần BE app dùng
│  ├─ CLAUDE.md        Claude Code đọc đầu tiên
│  ├─ AGENTS.md        dành cho AI khác
│  ├─ commands/        architecture.md · business-flow.md · check.md
│  ├─ rules/
│  │  ├─ agent/        permissions.md · workflow.md · multi-agent.md · token.md
│  │  ├─ code/         coding-rules.md · folder-structure.md · naming-conventions.md · api-rules.md
│  │  ├─ design/       design-system.md · ui-rules.md · components.md
│  │  └─ docs/         docs-placement.md · roadmap-sync.md
│  ├─ skills/          new-feature/ · validate/ · database-schema-designer/ · diagram-design/
│  ├─ hooks/           kiểm tra tự động (không cần mở hằng ngày)
│  └─ settings.json
├─ fe/                 Flutter: lib/ · test/ · assets/ · android/ · ios/ · web/ · pubspec.yaml
├─ webVuathau/        web + backend Vua Thầu (repo git riêng); BE ở webVuathau/VuaThau/backend/
└─ docs/               tài liệu cho người đọc
```

Mở Claude Code tại gốc dự án để quyền và hook trong `.claude/settings.json` có hiệu lực.

## Muốn sửa gì thì vào đâu

| Muốn đổi | File |
| --- | --- |
| Quyền hạn của AI | `.claude/rules/agent/permissions.md` |
| Cách viết code, đặt tên | `.claude/rules/code/` |
| Quy tắc giao diện, component | `.claude/rules/design/` |
| Giá trị màu, font, spacing | `.claude/hooks/config/tokens.json` |
| Thư viện được phép dùng (FE và BE) | `.claude/hooks/config/allowed-deps.json` |
| File bị khóa | `.claude/hooks/config/locked-paths.json` |

## Lệnh (chạy tại gốc dự án)

| Lệnh | Việc |
| --- | --- |
| `cd .claude/hooks` rồi `npm install` | Cài công cụ kiểm tra, một lần sau khi tải dự án về |
| `node .claude/hooks/validate.mjs` | Kiểm tra toàn bộ, gồm build |
| `node .claude/hooks/validate.mjs --quick` | Kiểm tra, bỏ bước build |
| `node .claude/hooks/validate.mjs --format` | Tự định dạng code rồi kiểm tra |
| `node .claude/hooks/config/build-tokens.mjs` | Sinh `fe/lib/core/theme/app_tokens.dart` sau khi đổi `tokens.json` |

Cần có Node.js 22.13 trở lên, `flutter`, `dart`, `go`, `gofmt` trong PATH.

Muốn đổi file bị khóa: con người tự chạy commit với `ALLOW_GOVERNANCE_CHANGE=1`.

Dùng GitHub: chép `.claude/hooks/ci/validate.yml` vào `.github/workflows/` để bật kiểm tra trên pull request; gắn nhãn `governance-approved` khi duyệt đổi file bị khóa.
