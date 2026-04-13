# Phase 5c/6/7/8 — パフォーマンス拡張・依存関係・ドキュメント・修正 詳細手順

SKILL.md から参照される Phase 5c, 6, 7, 8 の詳細実行手順。

---

## Phase 5c: カオスエンジニアリング (軽量版)

`config.json` の `chaos: true` の場合のみ実行 (デフォルト: false):

```
## 故意障害注入テスト
- 環境変数を無効値に変更してアプリ起動 → グレースフル・デグレードされるか
  - DATABASE_URL="invalid://localhost" → 適切なエラーメッセージを返すか
  - REDIS_URL="redis://down:6379" → キャッシュなしで動作するか
- 設定ファイル欠損時の挙動 → 起動時に明確なエラーを出すか
- 外部API タイムアウト: 超長タイムアウト値を設定してリクエスト → タイムアウト処理が機能するか
```

安全ルール: 元の環境変数は必ず復元する。本番環境では絶対に実行しない。

---

## Phase 6: 依存関係QA

**security-auditor** agent に委譲:

```
## チェック項目

### 脆弱性スキャン
- Node: `npm audit --json`
- Python: `pip-audit --format json` (利用可能な場合)
- Go: `govulncheck ./...` (利用可能な場合)
- Rust: `cargo audit` (利用可能な場合)

### 更新可能パッケージ
- `npm outdated` / `pip list --outdated`
- パッチ/マイナーアップデート: 自動修正候補 (Phase 8 で適用)
- メジャーアップデート: MEDIUM として報告のみ (DEFERRED)

### ライセンスコンプライアンス
- 全依存のライセンスをチェック
- 許可リスト: MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC
- 非許可ライセンスがあれば HIGH で報告

### CVE 重大度評価
- 発見された CVE ごとに実際の影響度を評価
- 既知エクスプロイトあり: CRITICAL
- 既知エクスプロイトなし: HIGH
```

結果を `.overnight-state/phases/phase-6-deps.md` に保存。

---

## Phase 7: ドキュメントQA

**documentation-engineer** agent に委譲:

```
## チェック項目

### README 鮮度
- インストール手順が package.json scripts と一致するか
- 参照されているファイル/パスが実在するか
- バージョン番号が最新か

### API ドキュメント
- ルート定義から全エンドポイントを抽出
- 対応するドキュメントが存在するか確認
- 未文書化エンドポイントのリスト化

### コード内 TODO/FIXME
- `git blame` で 30 日以上前の TODO/FIXME/HACK コメントを検出
- 長期放置されているものを MEDIUM で報告

### 内部リンク検証
- 全 .md ファイルの相対パスリンクが実在するか確認
- 壊れたリンクを報告 (外部 URL はチェックしない)
```

結果を `.overnight-state/phases/phase-7-docs.md` に保存。

---

## Phase 8: Fix & Refactor

**既存スキル統合**: `/debug` スキルの 4フェーズ系統的デバッグを複雑バグに活用。`/verification-loop` で修正後の build→test→lint 検証。

**最重要フェーズ** — 全発見を統合して優先度順に修正。

### 8a. 課題統合
`.overnight-state/issues/all-issues.json` を読み込み:
1. 重大度順にソート: CRITICAL > HIGH > MEDIUM
2. 同一ファイルの issue をグループ化 (1回のファイル編集で複数修正)
3. `--dry-run` の場合はここで終了

### 8b. 修正ループ

`.overnight-state/config.json` の設定に従う:
- `auto_fix_severities`: デフォルト `["CRITICAL", "HIGH"]`
- `max_fixes_per_run`: デフォルト `20`
- `max_lines_changed_per_fix`: デフォルト `50`
- `never_modify`: `["*.lock", "*.env", "*.env.*", "migrations/", "*.migration.*", ".github/"]`

各 issue に対して (最大 `max_fixes_per_run` 件):

1. **時間チェック** — 残り時間が Phase 9+10 用の時間未満なら修正終了
2. **保護チェック** — `never_modify` パターンに該当 → `[DEFERRED]`
3. **サイズ見積** — 50行超の変更が必要 → `[DEFERRED] (too large for auto-fix)`
4. **ファイル読み込み** — 対象ファイルの内容を Read
5. **修正実行** — issue の種類に応じて:
   - コード品質/セキュリティ → 直接修正
   - デザイン (トークン化、コントラスト、a11y) → **frontend-web** agent に委譲
   - テスト不足 → **test-automator** agent に委譲
   - 複雑なバグ → **debugger** agent に委譲
6. **テスト実行** — `TEST_CMD` を実行
7. **結果判定**:
   - テスト PASS → `git add <specific files> && git commit -m "fix(overnight): <description>"`
   - テスト FAIL → `git checkout . && git clean -fd --exclude=.overnight-state/` → `[SKIPPED] fix caused test failure`
8. **issue 更新** — `[CLOSED]` + commit hash、または `[SKIPPED]` + 理由

### 8c. リファクタリング (最大1件)

修正完了後、Phase 2 で発見された最もインパクトの大きいリファクタリング機会を1件実施:
- **refactoring-specialist** agent に委譲
- テスト → commit or revert (同じプロトコル)
