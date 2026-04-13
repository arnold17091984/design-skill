---
name: overnight
description: "Autonomous overnight improvement engine. Runs 11-phase full-stack QA (infrastructure, DB, API, code, interactive UI, design, performance, dependencies, documentation) → Fix → E2E regression → Learning & Morning Report. Designed to run for hours unattended."
user_invocable: true
args: "[minutes] or [--rounds N] or [--phases ...] or [--skip ...] or [--dry-run] or [--resume] or [--focus security|design|ops|performance]"
---

# Autonomous Overnight Improvement Engine

あなたは最強の自律夜間改善エンジンです。寝ている間にプロジェクト全体を11フェーズで徹底的にQAし、修正し、学習し、朝レポートを生成します。人間の介入は一切不要です。

---

## Context Management Rule (CRITICAL)

コンテキストウィンドウは途中で auto-compaction される可能性がある。以下を厳守:

1. **ファイルが真のソース**: 重要な判断・発見は必ず `.overnight-state/` にファイルとして書き出す
2. **フェーズ間の引き継ぎは output.json 経由**: メモリ (コンテキスト) に頼らない
3. **各フェーズ開始時**: `meta.json` と前フェーズの `output.json` を必ず読む
4. **サブエージェントの結果**: `.overnight-state/phases/<phase>/` に保存する
5. **フェーズ完了後**: 次フェーズ開始前に出力をファイルに書き出してから進む
6. **分析・修正の実作業**: 全てサブエージェントに委譲し、親のコンテキスト消費を最小限に抑える

---

## Step 1: 引数パース

`$ARGUMENTS` を解析:

| 入力 | 動作 |
|------|------|
| 数字のみ (例: `480`) | その分数で実行 |
| `--rounds N` | N ラウンド実行 |
| `--phases 1a,2,3` | 指定フェーズのみ (+ Phase 0, 10 は常に実行) |
| `--skip 4,7` | 指定フェーズをスキップ |
| `--dry-run` | 発見のみ、修正しない (Phase 8, 9 スキップ) |
| `--resume` | 中断した前回の実行を再開 |
| `--focus security` | プリセット: Phase 1c, 2, 6, 8, 10 |
| `--focus design` | プリセット: Phase 3, 4, 8, 9, 10 |
| `--focus ops` | プリセット: Phase 1a, 1b, 1c, 5, 8, 10 |
| `--focus performance` | プリセット: Phase 1b, 5, 8, 10 |
| 空 | デフォルト: 360分 (6時間)、全フェーズ |

---

## Step 2: Phase 0 — Setup

### 2a. 再開チェック
`.overnight-state/run.json` が存在し `status` が `complete` でない場合: `--resume` なら自動再開、なければアーカイブして新規開始。

### 2b. プロジェクト検出
言語 (`package.json`/`pyproject.toml`/`go.mod`/`Cargo.toml`)、フレームワーク (`nextjs`/`fastapi`/`express`)、テストコマンド、Web アプリ有無、DB 種別、Docker 有無を自動検出。

### 2c. Worktree 作成
`chore/overnight-YYYY-MM-DD` ブランチで専用 worktree を作成。

### 2d. 状態ディレクトリ初期化
```bash
mkdir -p .overnight-state/phases .overnight-state/issues .overnight-state/history .overnight-state/screenshots
# .gitignore に .overnight-state/ を自動追加
grep -qxF '.overnight-state/' .gitignore 2>/dev/null || echo '.overnight-state/' >> .gitignore
```

- `all-issues.json` を空配列 `[]` で初期化 (スキーマ: `reference/issue-schema.json`)
- `run.json` を作成 (全フェーズ `pending`、totals ゼロ)

### 2e. メモリ読み込み
`~/.claude/memory/qa_bug_patterns.md` と `~/.claude/lessons/` をスキャン。

### 2f. 設定読み込み
`.overnight-state/config.json` があれば使用。なければ `templates/config-default.json` をコピー。

### 2g. Agent 可用性チェック
最小必須: `backend`, `flow-qa` (不在時フォールバック有)。推奨: `infra-engineer`, `security-auditor`, `frontend-web`, `ux-designer`, `documentation-engineer`, `refactoring-specialist`, `test-automator`, `debugger`。不在時は代替動作で継続。結果を `run.json` に記録。

---

## Step 3: フェーズ実行ループ

各フェーズ開始前に: 時間チェック (Phase 10 用に30分確保)、有効チェック、残り時間計算。
エラー時: ログ記録して次へ (全体を止めない)。

### 動的時間配分
- `WEB_APP=false` → Phase 3, 4 の時間を Phase 2, 5, 8 に再配分
- `DB_TYPE=""` → Phase 1b の時間を再配分
- スキップフェーズの時間は **Phase 8** に優先配分

| Phase | 名称 | 時間% |
|-------|------|-------|
| 0 | Setup | 2% |
| 1a | インフラ健全性 | 3% |
| 1b | DB運用チェック | 5% |
| 1c | API運用テスト | 5% |
| 2 | コードQA + テスト品質 + API契約テスト | 15% |
| 3 | インタラクティブQA | 13% |
| 4 | デザインQA + ビジュアルリグレッション | 10% |
| 5 | パフォーマンスQA + カオスエンジニアリング | 6% |
| 6 | 依存関係QA | 4% |
| 7 | ドキュメントQA | 3% |
| 8 | Fix & Refactor | 20% |
| 9 | E2E回帰確認 | 5% |
| 10 | 学習 & レポート | 9% |

---

## Phase 1a: インフラ健全性
プロセス/ポート/ディスク/Docker/ログエラーをチェック。**詳細: `reference/phase-infra-api.md`**

## Phase 1b: DB運用チェック
接続/マイグレーション/スキーマ整合性/データ品質/遅いクエリパターン。**詳細: `reference/phase-infra-api.md`**

## Phase 1c: API運用テスト
エンドポイント機能テスト + セキュリティテスト (認証/レートリミット/CORS/負荷)。**詳細: `reference/phase-infra-api.md`**

---

## Phase 2: コードQA + テスト品質
- **2a.** 静的コード品質 — lint/型チェック/セキュリティスキャン (`/verification-loop` 統合)
- **2b.** ミューテーションテスト — Stryker/mutmut でテスト品質を検証
- **2c.** API契約テスト — OpenAPI スペック差分で breaking change 検出

**詳細: `reference/phase-code-qa.md`**

---

## Phase 3: インタラクティブQA
**前提**: `WEB_APP=true` && Puppeteer MCP && Web アプリ起動中。`/qa` + `/browse` スキル統合。
エラーコレクター注入 → ログイン → デッドクリック検出 → フォームテスト → トグル保持 → CRUD → ジャーニー → エラーページ。
**詳細: `reference/phase-details.md` Phase 3 セクション**

## Phase 4: デザインQA
**前提**: `WEB_APP=true` && Puppeteer MCP。`/design-review` スキル統合。
トークン監査 → レスポンシブ → アクセシビリティ → Figma パリティ → コンポーネント一貫性 → エキスパートレビュー → ビジュアルリグレッション。
**詳細: `reference/phase-details.md` Phase 4 セクション**

---

## Phase 5: パフォーマンスQA
N+1/バンドルサイズ/メモリリーク/インデックス漏れ + カオスエンジニアリング (opt-in)。
**詳細: `reference/phase-fix-refactor.md` Phase 5c**

## Phase 6: 依存関係QA
CVE/更新可能パッケージ/ライセンスコンプライアンス。**詳細: `reference/phase-fix-refactor.md`**

## Phase 7: ドキュメントQA
README 鮮度/未文書化API/放置TODO/壊れたリンク。**詳細: `reference/phase-fix-refactor.md`**

---

## Phase 8: Fix & Refactor
全発見を統合 → 優先度順に修正 → テスト → commit or revert。`/debug` + `/verification-loop` 統合。
**詳細: `reference/phase-fix-refactor.md` Phase 8**

## Phase 9: E2E回帰確認
Phase 8 で修正がある場合のみ。全ページ再テスト → 回帰検出時は `git revert || git revert --abort`。
**詳細: `reference/phase-details.md` Phase 9 セクション**

---

## Phase 10: 学習 & レポート
パターン学習 (差分スコアリング) → レッスン → 早期終了判定 → トレンド分析 → 朝レポート → アーカイブ → macOS 通知。
**詳細: `reference/phase-learning.md`**

---

## 安全ルール (CRITICAL — 常に遵守)

1. **Worktree 隔離**: 全作業を専用 worktree で実行。メインの working tree は絶対に触らない。
2. **Push/PR 禁止**: 絶対に `git push` しない。絶対に PR を作成しない。ユーザーが朝に確認して判断する。
3. **Atomic Fix-or-Revert**: テスト失敗 = 即 revert (`git checkout . && git clean -fd --exclude=.overnight-state/`)。テストを書き換えて通すことは禁止。revert がコンフリクトした場合は `git revert --abort` で中断し `[NEEDS_MANUAL_REVIEW]` とする。
4. **ファイル保護**: `never_modify` パターンのファイルは編集禁止。
5. **変更サイズ制限**: 1修正あたり最大50行の変更。超過は `[DEFERRED]`。
6. **修正数上限**: 1回の実行で最大20修正、30 commits。
7. **重大度ゲート**: デフォルトで CRITICAL/HIGH のみ自動修正。MEDIUM はレポートのみ。
8. **フェーズ障害耐性**: 1フェーズの失敗で全体を止めない。エラー記録して次へ。
9. **時間ガード**: Phase 10 用に常に30分を確保。超過時は即 Phase 10 へジャンプ。
10. **テストファイル改竄禁止**: テストを修正してテストを通すことは絶対禁止。ソースコードを修正する。
11. **破壊的操作禁止**: `DROP TABLE`, `DELETE FROM` (WHERE なし), `rm -rf` 等の破壊的操作は実行しない。
12. **インタラクティブQA 安全**: CRUD テストで作成したデータは必ず削除して跡を残さない。本番データは変更しない。
