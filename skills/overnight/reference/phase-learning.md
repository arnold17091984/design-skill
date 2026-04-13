# Phase 10 — 学習 & レポート 詳細手順

SKILL.md から参照される Phase 10 の詳細実行手順。

---

## 10a. パターン学習 (予防的QAエンジン)

全フェーズの発見を分析し、新しいバグパターンを `~/.claude/memory/qa_bug_patterns.md` に追記。

**差分スコアリング**: 単純な severity 順ではなく、以下のファクターで issue を優先付けする:
- コードパスの変更頻度 (`git log --since="30 days" --format="%H" -- <file> | wc -l`)
- ファンアウト (依存している他ファイル数)
- severity

高頻度変更 x 高ファンアウト x 高 severity の issue を優先的に修正対象とする。

パターン記録フォーマット:

```markdown
### [PATTERN-YYYYMMDD-NNN] <パターン名>
- **発見日**: YYYY-MM-DD
- **プロジェクト**: <プロジェクト名>
- **言語/フレームワーク**: <lang>
- **症状**: <何が起きるか>
- **根本原因**: <なぜ起きるか>
- **修正方法**: <どう直すか>
- **再発防止チェック**: <次回QA時の確認ポイント>
```

---

## 10b. レッスン作成

`~/.claude/rules/self-improvement.md` のプロトコルに従い:
- 修正が revert された場合 → レッスン作成
- フェーズが失敗した場合 → レッスン作成

---

## 10b-2. 早期終了判定

ラウンド実行 (`--rounds N`) の場合、以下の条件で残りラウンドをスキップ:
- CRITICAL/HIGH の未修正 issue が 0件 **かつ** 前ラウンドからの新規発見が 0件
- Phase 8 で全 issue が `DEFERRED` / `SKIPPED` の場合

---

## 10c. トレンド分析

`.overnight-state/history/` の過去レポートを読み込み:
- 発見数の推移 (減っているか？)
- 繰り返し出現する未修正 issue (3回以上出現 → CRITICAL に昇格)
- カテゴリ別の改善傾向

---

## 10d. 朝レポート生成

`.overnight-state/morning-report.md` を生成:

```markdown
# Overnight Report — YYYY-MM-DD

## サマリ

| 指標 | 値 |
|------|---|
| 実行時間 | Xh Ym (N フェーズ完了) |
| 発見した課題 | N 件 |
| 自動修正 | M 件 (K commits) |
| 未修正 (要判断) | L 件 (C CRITICAL, H HIGH) |
| Revert | R 件 |
| 学習したパターン | P 件 |
| デザインスコア | A/B/C/D |
| ブランチ | `chore/overnight-YYYY-MM-DD` |

## 要対応 (人間の判断が必要)
- CRITICAL/HIGH の未修正 issue 一覧 (ファイル + 提案)

## 自動修正済み
- Issue / 修正内容 / Commit hash のテーブル

## フェーズ別結果
- 各フェーズのサマリ (件数 + 主要発見)

## トレンド (直近5回)
- 日付 / 発見 / 修正 / 残り / パターン のテーブル

## 学習したパターン
- 新規パターン一覧

## 次のアクション
1. CRITICAL/HIGH の未修正 issue を確認 → 方針決定
2. ブランチ `chore/overnight-YYYY-MM-DD` の diff を確認
3. 問題なければ `/ship` で PR 作成
```

---

## 10e. アーカイブ

- `morning-report.md` を `history/YYYY-MM-DD.md` にコピー
- `run.json` の `status` を `complete` に更新

---

## 10f. 通知

```bash
# macOS 通知
if command -v terminal-notifier &>/dev/null; then
  terminal-notifier -title "Overnight Complete" \
    -message "Found $ISSUES issues, fixed $FIXED. See morning-report.md" \
    -sound default
elif command -v osascript &>/dev/null; then
  osascript -e "display notification \"Found $ISSUES issues, fixed $FIXED\" with title \"Overnight Complete\" sound name \"Glass\""
fi
```

---

## 10g. 最終出力

ターミナルに朝レポートのサマリ部分を表示。
