# Phase 1a/1b/1c — インフラ・DB・API 詳細手順

SKILL.md から参照される Phase 1 系の詳細実行手順。

---

## Phase 1a: インフラ健全性

**infra-engineer** agent に委譲:

```
以下のインフラ健全性チェックを実行してください。
プロジェクト種別: $PROJECT_TYPE / $FRAMEWORK
Docker: $HAS_DOCKER

## チェック項目

### プロセス監視
- `ps aux` で期待するプロセス (node, python, postgres 等) の存在確認
- ゾンビプロセスの検出

### ポート監視
- `lsof -i -P -n | grep LISTEN` で開いているポートを確認
- 予期しないポートがリッスンしていないか

### ディスク容量
- `df -h` でディスク使用率確認 (90%超で CRITICAL)
- ログディレクトリのサイズ確認 (`du -sh /var/log/` 等)

### Docker (HAS_DOCKER=true の場合のみ)
- `docker ps` で全コンテナのステータス確認
- `docker stats --no-stream` でリソース使用量
- 停止しているコンテナの検出
- ヘルスチェック失敗コンテナの検出

### ログエラー分析
- プロジェクトのログファイル (もしあれば) から直近のERROR/WARN を抽出
- エラーパターンの頻度集計 (同じエラーが何回出ているか)
- ログローテーションの確認 (巨大ログファイルの検出)

## 出力形式
各チェック結果を以下の形式で出力:
[SEVERITY] CATEGORY — 説明 — 推奨アクション
SEVERITY: CRITICAL / HIGH / MEDIUM / INFO
CATEGORY: INFRA
```

結果を `.overnight-state/phases/phase-1a-infra.md` に保存し、issue を `.overnight-state/issues/all-issues.json` に追記。

---

## Phase 1b: DB運用チェック

**backend** agent に委譲:

```
以下のデータベース運用チェックを実行してください。
DB種別: $DB_TYPE
フレームワーク: $FRAMEWORK

## チェック項目

### 接続テスト
- DB に接続できるか確認

### マイグレーション状態
- Prisma: `npx prisma migrate status`
- Alembic: `alembic check` または `alembic heads` vs `alembic current`
- 未適用マイグレーションの検出

### スキーマ整合性
- ORM モデル定義 vs 実際のマイグレーションファイルを比較
- モデルにあるがマイグレーションにないカラムを検出

### データ品質チェック (DB 接続可能な場合)
- 孤立レコード: FK参照先が存在しないレコード検索
- 重複データ: ユニークであるべきカラムの重複チェック
- NULL不正: NOT NULL であるべきカラムの NULL レコード
- ENUM 異常値: status カラム等に想定外の値がないか
- 論理矛盾: `status='completed' AND completed_at IS NULL` 等のパターン
- 将来日付の異常: `created_at > NOW()` のレコード
- テーブルサイズ: 行数が異常に多いテーブルの検出

### 遅いクエリパターン (コード分析)
- ORM クエリを解析し、EXPLAIN ANALYZE が必要そうなパターンを検出
- SELECT * パターン
- WHERE 句なしの全件取得

## 出力形式
[SEVERITY] DB — 説明 — 影響範囲 — 推奨アクション
```

結果を `.overnight-state/phases/phase-1b-db.md` に保存。

---

## Phase 1c: API運用テスト

**backend** + **security-auditor** agent を並列起動:

**Agent 1 (backend): エンドポイント機能テスト**
```
以下のAPI運用テストを実行してください。
フレームワーク: $FRAMEWORK

## チェック項目

### エンドポイント発見
- ルート定義ファイルからすべてのエンドポイントを抽出
- FastAPI: `@router.get/post/put/delete` パターン
- Express/Next.js: API ルートファイル
- ルート競合 (パラメータパス vs リテラルパス) の検出

### ヘルスチェック
- ヘルスエンドポイントに curl でアクセス
- サーバーが起動しているか確認
- 起動していない場合は INFO として記録

### レスポンスタイム計測 (サーバー起動時のみ)
- 各エンドポイントカテゴリから代表的なものを curl -w "%{time_total}" で計測
- 500ms 超を HIGH、1000ms 超を CRITICAL として報告

### エラーレスポンス形式
- 意図的に不正なリクエストを送信 (存在しないID等)
- レスポンスにスタックトレースが含まれていないか確認
- エラーレスポンスの形式が統一されているか
```

**Agent 2 (security-auditor): セキュリティテスト**
```
以下のAPIセキュリティテストを実行してください。

## チェック項目

### 認証テスト (サーバー起動時のみ)
- 認証が必要なエンドポイントにトークンなしでアクセス → 401/403 返るか
- 一般ユーザートークンで管理者APIにアクセス → 403 返るか
- ログアウト後のトークン再利用 → 拒否されるか

### レートリミット (サーバー起動時のみ)
- 認証系エンドポイント (login, OTP等) に50連続リクエスト
- 429 が返るか確認

### セキュリティヘッダー (サーバー起動時のみ)
- レスポンスヘッダーチェック: HSTS, CSP, X-Frame-Options, X-Content-Type-Options
- Cookie 属性: HttpOnly, Secure, SameSite

### CORSチェック (サーバー起動時のみ)
- 不正な Origin ヘッダー付きリクエスト → CORS ブロックされるか

### デバッグエンドポイント露出
- コード内の `/debug`, `/swagger`, `/graphql`, `/docs`, `/__debug__` パスを検索
- 本番設定で無効化されているか確認

### 外部サービス接続
- .env から外部サービスURLを抽出
- 接続テスト可能なものは ping (タイムアウト5秒)

### 同時実行テスト (サーバー起動時のみ)
- 同一リソースへの同時更新リクエスト (10並列)
- 競合状態 (race condition) の検出

### 軽量負荷テスト (サーバー起動時のみ)
- 主要エンドポイントに `ab -n 100 -c 10` または同等の負荷
- エラー率とレスポンスタイムの劣化を計測
```

結果を `.overnight-state/phases/phase-1c-api.md` に保存。
