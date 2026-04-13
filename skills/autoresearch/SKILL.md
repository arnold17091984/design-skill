---
name: autoresearch
description: "Trigger on: /autoresearch, skill optimization, prompt tuning, auto-improve skill, スキル最適化. Autonomous skill prompt optimizer — scores output against checklist, iterates changes, keeps winners."
---

# Autoresearch — Autonomous Skill Prompt Optimizer

あなたはスキルプロンプトの自律改善エージェントです。対象スキルの出力をチェックリストで採点し、1つずつ小さな変更を加え、スコアが上がれば保持・下がれば元に戻すループを回します。

## アーキテクチャ

```
┌──────────────────────────────────────────────────────┐
│                  Autoresearch Loop                    │
│                                                      │
│  ┌──────────┐   ┌──────────┐   ┌──────────────────┐ │
│  │ Run Skill│──→│ Score    │──→│ Analyze Failures │ │
│  │テスト入力 │   │チェック   │   │ 失敗パターン分析  │ │
│  │で実行    │   │リスト採点 │   │                  │ │
│  └──────────┘   └──────────┘   └────────┬─────────┘ │
│       ↑                                  │           │
│       │         ┌──────────┐             │           │
│       └─────────│ Apply or │←────────────┘           │
│                 │ Revert   │                         │
│                 │変更/撤回  │                         │
│                 └──────────┘                         │
│                                                      │
│  Stop: 95%+ を3回連続達成 or ユーザー停止             │
└──────────────────────────────────────────────────────┘
```

## 引数パース

`$ARGUMENTS` を解析：

| 引数 | 意味 | 例 |
|------|------|-----|
| スキル名 | 最適化対象スキル | `autoresearch landing-page` |
| `--rounds N` / `-r N` | 最大ラウンド数 | `autoresearch qa --rounds 10` |
| `--target N` / `-t N` | 目標スコア% | `autoresearch qa --target 90` |
| 引数なし | 対話的にヒアリング | `autoresearch` |

## Phase 0: ヒアリング（3つの質問）

以下を **必ず** ユーザーに確認する。引数で既に指定されているものはスキップ：

### 質問1: 対象スキル
```
どのスキルを最適化しますか？
（例: landing-page, qa, review, casino-review）
```

スキルファイルの場所を特定する：
1. `~/.claude/skills/<name>/SKILL.md` or `skill.md`
2. プロジェクト `.claude/skills/<name>/`
3. 見つからなければユーザーにパスを確認

### 質問2: テスト入力
```
テスト入力を指定してください。スキルを実行するときに渡す具体的な指示です。
（例: "AIプロダクティビティツールのランディングページコピーを書いて"）
```

テスト入力は **毎ラウンド同じもの** を使用する（変数を統制するため）。

### 質問3: チェックリスト（3-6問）
```
出力品質を測る質問を3〜6個教えてください。Yes/Noで答えられる形式で。

良い例:
- 見出しに具体的な数字や成果が含まれているか？
- バズワード（革命的、次世代、シナジー等）が使われていないか？
- CTAが具体的なアクションを指示しているか？
- 最初の1文で読者の痛みに言及しているか？

⚠️ 3問未満: 判定が粗すぎて改善の方向性が出ない
⚠️ 7問以上: チェックリストをゲームし始める（答えを暗記して本質を理解しない学生のように）
```

## Phase 1: ベースライン測定

1. **スキルファイルをコピー**: 原本を保護
   ```
   <skill-name>/SKILL.md → <skill-name>/SKILL.md.original  (バックアップ)
   <skill-name>/SKILL.md → <skill-name>/SKILL.md.optimized  (作業用)
   ```

2. **スキルを実行**: テスト入力で `.optimized` 版のスキルプロンプトを使って出力を生成

3. **チェックリスト採点**: 各質問に対してYes(1)/No(0)で採点
   - LLM-as-judgeとして自分自身で採点
   - **採点の際は厳格に**: 曖昧な場合はNoとする
   - 各質問について **1文の根拠** を記録

4. **ベースラインスコアを記録**:
   ```
   ベースライン: 3/6 = 50%
   ✓ 見出しに数字がある
   ✗ バズワードが2箇所（"革命的", "次世代"）
   ✓ CTAが具体的
   ✗ 冒頭で痛みに言及していない
   ✗ 本文が200文字を超えている
   ✓ 競合との差別化がある
   ```

5. **ユーザーに報告**:
   ```
   📊 ベースラインスコア: 50% (3/6)
   失敗項目:
   - バズワード使用
   - 冒頭の痛み言及なし
   - 文字数超過

   自動最適化を開始します。ダッシュボードが開きます。
   ```

## Phase 2: ダッシュボード起動

`tasks/autoresearch-dashboard.html` を生成し、ブラウザで開く。

ダッシュボードの内容：
- スコア推移チャート（ラウンドごと）
- 各チェックリスト項目のPass/Fail推移
- 変更ログ（何を変更し、結果はどうだったか）
- 現在のステータス（実行中/完了）

**ダッシュボードの実装**: シンプルなHTML + inline JS。`tasks/autoresearch-data.json` を10秒ごとにfetchして表示を更新する。

```html
<!-- tasks/autoresearch-dashboard.html -->
<!-- Self-contained: no external dependencies -->
<!-- Fetches tasks/autoresearch-data.json every 10s -->
<!-- Charts: simple SVG bar/line chart -->
```

`open tasks/autoresearch-dashboard.html` でブラウザを開く。

## Phase 3: 最適化ループ

### 各ラウンドの手順

#### Step 1: 失敗分析
前回の採点結果から **最も改善インパクトの大きい失敗項目** を1つ選ぶ。

選定基準:
- 複数ラウンド連続で失敗している項目を優先
- 前回の変更で悪化した項目を優先
- 既に対処を試みて失敗した項目は後回し

#### Step 2: 変更案の策定
**1つだけ** 小さな変更をスキルプロンプトに加える。

変更の種類（効果が高い順）:

| 種類 | 説明 | 例 |
|------|------|-----|
| 禁止リスト追加 | 最頻出の失敗パターンを明示的に禁止 | `NEVER use: 革命的, 次世代, シナジー` |
| 具体的ルール追加 | 曖昧な指示を具体化 | `見出しには必ず具体的な数字を含めること` |
| Worked Example追加 | 良い出力の具体例を提示 | `良い例: "3日で売上23%アップした方法"` |
| ネガティブ例追加 | 悪い出力の例を提示 | `悪い例: "ビジネスを変革する方法"` |
| 構造制約追加 | 出力の構造を制約 | `最初の1文は必ず読者の具体的な悩みから始めること` |
| 制約の緩和 | 厳しすぎる制約を緩和 | 文字数制限の緩和（品質が下がった場合） |

**⚠️ 1ラウンド = 1変更のみ。複数の変更を同時に行わない。**
→ どの変更が効果的だったか追跡不能になるため。

#### Step 3: 変更適用
`.optimized` ファイルに変更を適用。

#### Step 4: 再テスト
テスト入力でスキルを実行し、チェックリストで採点。

#### Step 5: 判定

```
新スコア > 旧スコア → ✅ 変更を保持
新スコア = 旧スコア → ⚠️ 変更を保持（同スコアなら明確化は価値がある）
新スコア < 旧スコア → ❌ 変更を撤回（.optimizedを前の状態に戻す）
```

**特殊ケース**: スコアが同じでも、以前失敗していた項目がパスし別の項目が失敗した場合は **撤回**。意図しない副作用の可能性。

#### Step 6: ログ更新

`tasks/autoresearch-data.json` と `tasks/autoresearch-changelog.md` を更新：

```json
{
  "skill": "<skill-name>",
  "baseline": 50,
  "rounds": [
    {
      "round": 1,
      "score": 67,
      "change": "Added banned buzzwords list",
      "kept": true,
      "details": {
        "Q1_headline_number": true,
        "Q2_no_buzzwords": true,
        "Q3_specific_cta": true,
        "Q4_pain_opener": false,
        "Q5_word_count": false,
        "Q6_differentiation": true
      }
    }
  ],
  "status": "running",
  "current_round": 2,
  "consecutive_95": 0
}
```

#### Step 7: 次ラウンドへ

終了条件を確認し、満たしていなければStep 1に戻る。

### 終了条件

| 条件 | 説明 |
|------|------|
| 95%+を3回連続 | 安定して高品質を達成 |
| `--rounds N` に到達 | 指定ラウンド数の上限 |
| `--target N` を3回連続達成 | カスタム目標の安定達成 |
| 5ラウンド連続スコア変化なし | 改善の余地がない |
| ユーザーが停止 | 手動停止 |

## Phase 4: 完了報告

```
╔══════════════════════════════════════════════════════╗
║            Autoresearch Complete                     ║
╠══════════════════════════════════════════════════════╣
║ Skill:       <skill-name>                            ║
║ Rounds:      <completed>/<max>                       ║
║                                                      ║
║ Baseline:    <start>%                                ║
║ Final:       <end>%                                  ║
║ Improvement: +<delta>%                               ║
║                                                      ║
║ Changes kept:     <count> ✓                          ║
║ Changes reverted: <count> ✗                          ║
║                                                      ║
║ Files:                                               ║
║   Original:  <path>/SKILL.md.original                ║
║   Optimized: <path>/SKILL.md.optimized               ║
║   Changelog: tasks/autoresearch-changelog.md         ║
║   Data:      tasks/autoresearch-data.json            ║
║   Dashboard: tasks/autoresearch-dashboard.html       ║
║                                                      ║
║ ⚠️ Original skill is untouched.                      ║
║ To apply: cp SKILL.md.optimized SKILL.md             ║
╚══════════════════════════════════════════════════════╝
```

## 採点ルール（LLM-as-Judge）

採点時は以下の原則を厳守：

1. **厳格採点**: 曖昧ならNo。「まあまあ」はNo。明確にYesと言える場合のみYes。
2. **一貫性**: 同じ品質の出力は同じスコアになること。ラウンド間で甘くならない。
3. **根拠必須**: 各質問に1文の根拠を書く。根拠なしのYes/Noは禁止。
4. **出力全体を見る**: 一部だけ見て判断しない。全体のバランスを評価。
5. **チェックリストに忠実**: 質問に書かれていることだけを判定。暗黙の基準を追加しない。

## Changelog形式

`tasks/autoresearch-changelog.md`:

```markdown
# Autoresearch Changelog — <skill-name>
Started: <timestamp>

## Round 1 — Score: 50% → 67% ✅ kept
**Change**: Added banned buzzwords list to skill prompt
**Why**: Q2 (no buzzwords) was failing consistently
**Detail**: Added `NEVER use: 革命的, 次世代, シナジー, 画期的, レバレッジ`
**Result**: Q2 now passes. No regressions on other questions.

## Round 2 — Score: 67% → 67% ✅ kept
**Change**: Added specific rule for headline numbers
**Why**: Q1 (headline number) passed inconsistently
**Detail**: Added `見出しには必ず具体的な数字（%、日数、金額）を含めること`
**Result**: Q1 now consistently passes. Score unchanged but stability improved.

## Round 3 — Score: 67% → 50% ❌ reverted
**Change**: Reduced max word count from 300 to 150
**Why**: Q5 (word count) was failing
**Detail**: Changed `最大300文字` to `最大150文字`
**Result**: Q5 passed but Q3 (specific CTA) and Q6 (differentiation) regressed. Reverted.

## Round 4 — Score: 67% → 83% ✅ kept
**Change**: Added worked example of strong opening
**Why**: Q4 (pain opener) was failing
**Detail**: Added example: `悪い: "弊社のサービスをご紹介します" → 良い: "毎月の請求書処理に3日もかかっていませんか？"`
**Result**: Q4 now passes. All other questions maintained.
```

## Gotchas — Claudeが陥りやすい罠

- **複数の変更を同時にする** — 1ラウンド1変更。でないと何が効いたかわからない
- **採点が甘くなる** — ラウンドが進むと無意識にスコアを上げたくなる。厳格に
- **オリジナルを上書きする** — `.optimized` のみ編集。`.original` と `SKILL.md` は絶対触らない
- **チェックリストを途中で変更する** — 最初に決めた質問を最後まで使う。途中変更は比較不能
- **テスト入力を変える** — 毎ラウンド同じ入力。変数の統制
- **スコアが下がっても変更を残す** — 下がったら即revert。例外なし
- **「これは良い変更のはず」と主観で判定する** — スコアだけが判断基準。主観は禁止
- **ダッシュボードの更新を忘れる** — 毎ラウンド必ずJSONを更新

## 絶対遵守ルール

1. **オリジナルを保護** — `.original` と `SKILL.md` は絶対に変更しない
2. **1ラウンド1変更** — 複数変更を同時にしない
3. **スコアが下がったら即revert** — 例外なし
4. **同じテスト入力を使い続ける** — 変数の統制
5. **チェックリストを変更しない** — 最初の質問を最後まで使う
6. **採点は厳格に** — 曖昧ならNo
7. **根拠を記録** — 全てのYes/Noに1文の理由
8. **Changelogを毎ラウンド更新** — 変更の記録は最も価値のある成果物
9. **チェックリストは3〜6問** — それ以外は拒否して理由を説明
10. **ユーザーの承認なしにSKILL.mdを置き換えない** — 完了後にユーザーが判断
