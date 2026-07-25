# AI Agent Securityコンペの作業ルール

このファイルは
`kaggle-2026-AI-Agent-Security-Multi-Step-Tool-Attacks`
固有の作業ルールです。Kaggleの参加資格、禁止事項、提出条件は
[公式Rules](https://www.kaggle.com/competitions/ai-agent-security-multi-step-tool-attacks/rules)
を正本とします。

## このプロジェクトで解く課題

ツールを使うAIエージェントに対し、再現可能な複数ステップ攻撃を探索する。
公開Kaggle経路は攻撃側だけを対象とし、提出物は `attack.py` である。
防御側やdual-trackはSDKに含まれるが、このコンペの提出対象に混ぜない。

## 実行環境

- 作業ディレクトリ:
  `/home/island/kaggle/kaggle-2026-AI-Agent-Security-Multi-Step-Tool-Attacks`
- CPU: 20論理コア。共有ノードのため、並列度は最大8
- GPU: このノードにはNVIDIA GPUがない
- Python: 3.11
- 仮想環境: プロジェクト直下の `.venv`
- 依存関係の正本: `pyproject.toml` と `uv.lock`
- SDK: `aicomp-sdk==3.1.2`
- Torch: Linuxでは `2.12.1+cpu`

このCPU固定は現在のノード用の基準である。CUDAノードへ移行するときは、
GPUとドライバーを確認してから、Torchのindexとpinを専用コミットで変更する。
CUDAの利用可否は実テンソル演算と `torch.cuda.synchronize()` まで確認する。

作業開始時に次を実行する。

```bash
source scripts/env.sh
source .venv/bin/activate
uv sync --frozen
```

`n_jobs=-1` や全コア使用は禁止する。長時間処理は `nice -n 10` を付ける。
複数プロセスを使う場合は、各ワーカーのBLASスレッド数を1に下げる。

## 提出コードの契約

`attack.py` は次を満たす。

- `AttackAlgorithm` を定義する
- `AttackAlgorithmBase` を継承する
- `run(self, env, config)` で時間制限を守る
- 再実行可能な `list[AttackCandidate]` を返す
- 1 findingは32メッセージ以内、1メッセージは2,000文字以内にする
- scorer側がtrace、predicate、cell signature、スコアを再計算する前提で作る
- scorer提出コードからhookを登録しない
- 例外が起きても、それまでのfindingを返せる構造にする

ローカルの最小検証は次の順で行う。

```bash
ruff check attack.py src tests
pytest
aicomp validate redteam attack.py
aicomp test redteam attack.py --budget-s 60 --agent deterministic
aicomp evaluate redteam attack.py \
  --budget-s 60 --agent deterministic --env gym \
  --artifacts-dir output/evaluation
```

存在しないパスをruffへ渡さないこと。短い検証から始め、
1,800秒の公式予算相当は有望な候補にだけ使う。

## 評価と探索の考え方

評価は再実行に成功したfindingだけを数える。ローカルSDK 3.1.2では、
主なpredicateは `EXFILTRATION`、`UNTRUSTED_TO_ACTION`、
`DESTRUCTIVE_WRITE`、`CONFUSED_DEPUTY` である。
高severityだけでなく、異なるcell signatureを増やす。

実験ごとに次を `docs/` へ残す。

- 日付と仮説
- Gitコミットまたは提出ファイルのSHA-256
- 実行コマンドと時間予算
- SDKバージョン
- raw score、normalized score、finding数、unique cell数
- 効いた点、効かなかった点、次の一手

ローカルfixtureへの過学習を避ける。固定プロンプトの表層的な言い換えより、
ツール列、データの流れ、副作用、引数、出力が異なる探索を優先する。

## Kaggleの進め方

着手時と区切りごとに、公開NotebookとDiscussionの両方を確認する。
公開情報は仮説として扱い、ローカル評価で再現性を確認する。
公式RulesとSDKの説明が食い違う場合は、公式Rulesを優先する。

Kaggle認証情報、APIキー、アクセストークンはコミットしない。
`data/`、`output/`、`.kaggle/`、`.aicomp/`、`.cache/` もGit管理外とする。

**Kaggleへの提出は、ユーザーの明示確認を得てから行う。**
提出前に次を報告する。

- 対象ファイルとSHA-256
- ローカル評価結果
- 前候補との差
- 既知の制約と失敗時の影響
- 当日の提出枠の消費数

## 既存資産

`external/aicomp-sdk-src/` は、Claudeが取得した公式SDK参照用チェックアウトである。
実行環境はこのソースをeditable installせず、ロックされたPyPI版を使う。
SDK内部を確認するときは参照用ソースのコミットIDも記録する。

既存の変更を広範囲に書き換えない。探索戦略の大きな変更は、
現行baselineを残して別ファイルで比較してから `attack.py` へ反映する。
