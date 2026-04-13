# Phase 2 — コードQA + テスト品質 詳細手順

SKILL.md から参照される Phase 2 の詳細実行手順。

---

## 2a. 静的コード品質 (flow-qa または代替)

**既存スキル統合**: `/verification-loop` スキルの build→型チェック→lint→テスト→セキュリティフローを活用。

**flow-qa** agent に委譲 (利用可能な場合)。不在時は以下を直接実行:

```
## チェック項目
- lint: プロジェクトの lint コマンド実行
- 型チェック: `tsc --noEmit` (TypeScript) / `mypy` (Python)
- 既知バグパターン (~/.claude/memory/qa_bug_patterns.md) をスキャン
- `/security-review` スキルのチェックリストに基づくセキュリティスキャン
- MEDIUM レベルの問題も報告に含める
```

---

## 2b. ミューテーションテスト (テスト品質の品質保証)

テストが本当にバグを検出できるか検証する:

```bash
# Node.js/TypeScript
if command -v npx &>/dev/null && [ -f "stryker.conf.js" ] || [ -f "stryker.conf.mjs" ]; then
  npx stryker run --reporters json --jsonReporter.fileName .overnight-state/phases/mutation-report.json
fi

# Python
if command -v mutmut &>/dev/null; then
  mutmut run --paths-to-mutate src/ --runner "python -m pytest" --no-progress
fi
```

- Mutation score 80% 未満のファイル → `[HIGH] CODE — Low mutation score (X%) in <file>, tests may not catch real bugs`
- Stryker/mutmut が未インストールの場合 → `SKIPPED (mutation test tools not installed)`

---

## 2c. API 契約テスト (OpenAPI 差分検出)

```bash
# OpenAPI スペックが存在する場合
if [ -f "openapi.yaml" ] || [ -f "openapi.json" ] || [ -f "swagger.json" ]; then
  # 前回コミットとの差分を比較
  git show HEAD~1:openapi.yaml > /tmp/old-spec.yaml 2>/dev/null
  # breaking change を検出 (フィールド削除、型変更、必須化)
fi
```

- Breaking change 検出 → `[CRITICAL] API — Breaking change in API spec: <detail>`

結果の issue を `.overnight-state/issues/all-issues.json` に追記。
