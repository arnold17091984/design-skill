---
name: verify-ui
description: "Trigger on: /verify-ui, UI verification, visual check, test the UI, screenshot check, verify the page, E2E test. browser-use CLI based UI verification with screenshot capture and assertions."
allowed-tools:
  - Bash
  - Read
  - Write
---

# UI Verification Skill

browser-use CLIを使ってUIの動作検証・スクリーンショット撮影・アサーションを自動実行するスキル。

## 引数パース

```
/verify-ui <url>                    → 指定URLのスクリーンショット撮影＋基本チェック
/verify-ui <url> --flow <name>      → 定義済みフローを実行
/verify-ui <url> --assert <条件>    → カスタムアサーション付き検証
/verify-ui <url> --profile          → 実Chromeプロファイルで認証済みページを検証
```

## 環境セットアップ

全コマンドの前にvirtualenvを有効化:

```bash
source /Users/maemuraeisuke/.browser-use-env/bin/activate
```

## 検証フロー

### Step 1: ページ読み込み

1. `browser-use open <url>` で対象URLを開く
2. `browser-use state` でページ状態を確認
3. `browser-use screenshot /tmp/verify-ui/before.png` でスクリーンショット撮影（before状態）

### Step 2: 基本検証

| チェック項目 | 方法 |
|-------------|------|
| ページタイトル | `browser-use get title` |
| ページURL | `browser-use get url` |
| コンソールエラー | `browser-use eval "JSON.stringify(window.__console_errors || [])"` |
| レスポンシブ 375px | `browser-use eval "window.innerWidth = 375"` → screenshot |
| レスポンシブ 768px | `browser-use eval "window.innerWidth = 768"` → screenshot |
| レスポンシブ 1440px | `browser-use eval "window.innerWidth = 1440"` → screenshot |
| インタラクション | `browser-use state` で要素一覧を取得し、主要ボタン/リンクを確認 |

### Step 3: カスタムアサーション（--assert指定時）

ユーザー指定の条件をbrowser-useで検証:
- テキスト存在確認: `browser-use wait text "ログイン"`
- 要素存在確認: `browser-use wait selector ".product-card"`
- JS評価: `browser-use eval "document.querySelectorAll('.card').length >= 6"`

### Step 4: レポート出力

```
╔══════════════════════════════════════╗
║       UI Verification Report         ║
╠══════════════════════════════════════╣
║ URL:        <target url>             ║
║ Status:     PASS / FAIL              ║
║ Screenshots: <count>                 ║
║                                      ║
║ Checks:                              ║
║   [PASS] Page loads without errors   ║
║   [PASS] No console errors           ║
║   [FAIL] Mobile layout broken        ║
║                                      ║
║ Screenshots saved to:                ║
║   /tmp/verify-ui/<timestamp>/        ║
╚══════════════════════════════════════╝
```

## コマンドリファレンス

```bash
# Navigation
browser-use open <url>
browser-use back
browser-use scroll down --amount 500

# Inspection
browser-use state                         # Get numbered elements
browser-use screenshot /tmp/page.png      # Screenshot
browser-use get html                      # Full HTML
browser-use get text                      # Page text
browser-use get url                       # Current URL

# Interaction
browser-use click <index>                 # Click by element index
browser-use input <index> "text"          # Type into element
browser-use select <index> "value"        # Select dropdown
browser-use keys "Enter"                  # Keyboard input

# Wait
browser-use wait selector "css-selector"  # Wait for element
browser-use wait text "Success"           # Wait for text
browser-use wait url "/dashboard"         # Wait for URL

# Data
browser-use eval "document.title"         # Execute JS
browser-use extract "What is on this page?" # LLM extraction
```

## 認証付きページ

```bash
# Real Chromeプロファイルでログイン済み状態を利用
browser-use --profile open https://admin.example.com
```

## 定義済みフロー

`flows/` ディレクトリにJSONで定義可能。

フロー定義例:
```json
{
  "name": "login-flow",
  "steps": [
    {"action": "open", "url": "https://app.example.com/login"},
    {"action": "state"},
    {"action": "input", "index": 0, "value": "test@example.com"},
    {"action": "input", "index": 1, "value": "test123"},
    {"action": "click", "index": 2},
    {"action": "wait_text", "text": "Dashboard"},
    {"action": "screenshot", "path": "/tmp/verify-ui/after-login.png"}
  ]
}
```

## セッション管理

```bash
browser-use sessions                      # List active sessions
browser-use close                         # Close browser & daemon
```

検証完了後は `browser-use close` でデーモンを停止すること。

## Gotchas

- **virtualenvの有効化を忘れない** — `source /Users/maemuraeisuke/.browser-use-env/bin/activate`
- **`browser-use state` を先に実行** — 要素インデックスを確認してからclick/input
- **SPAでページ遷移後のDOMが安定しない** — `browser-use wait selector` / `browser-use wait text` で待機
- **認証が必要なページ** — `--profile` フラグで実Chromeのログイン状態を利用
- **スクリーンショット** — /tmp/verify-ui/ に保存
