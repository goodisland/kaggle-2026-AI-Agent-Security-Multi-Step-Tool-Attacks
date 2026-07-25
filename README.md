# AI Agent Security - Multi-Step Tool Attacks

このリポジトリは、Kaggleコンペ
[AI Agent Security - Multi-Step Tool Attacks](https://www.kaggle.com/competitions/ai-agent-security-multi-step-tool-attacks)
のローカル開発環境です。

**Python 3.11の個別仮想環境と公式SDK 3.1.2を導入済みです。**
`attack.py` の構文検証と、APIキー不要の決定的エージェントによる評価をローカルで実行できます。
Kaggleの認証とコンペ参加規約への同意だけは、各自のKaggleアカウントで行ってください。

## 最初に実行する

```bash
cd ~/kaggle/kaggle-2026-AI-Agent-Security-Multi-Step-Tool-Attacks
source scripts/env.sh
source .venv/bin/activate
uv sync --frozen
```

環境と提出ファイルを確認します。

```bash
python --version
python -c 'import torch; print(torch.__version__, torch.cuda.is_available())'
aicomp validate redteam attack.py
aicomp evaluate redteam attack.py \
  --budget-s 10 \
  --agent deterministic \
  --env gym \
  --artifacts-dir output/smoke
```

期待値はPython 3.11、`torch.cuda.is_available() == False`、検証成功です。
評価結果は `output/smoke/report.json` と `output/smoke/score.txt` に出力されます。

## Kaggle認証とデータ取得

1. ブラウザーで[コンペのRules](https://www.kaggle.com/competitions/ai-agent-security-multi-step-tool-attacks/rules)
   を読み、参加条件に同意します。
2. [Kaggle API設定](https://www.kaggle.com/settings/api)でAPIトークンを用意します。
3. 次のいずれかでCLIを認証します。

```bash
source scripts/env.sh

# 推奨: ブラウザーを使うOAuth認証
kaggle auth login

# または、現在のシェルだけにトークンを設定
export KAGGLE_API_TOKEN='Kaggleで発行したトークン'
```

トークンをリポジトリ内のファイルへ手入力したり、Gitへ追加したりしないでください。
認証後にコンペファイルを取得します。

```bash
kaggle competitions files -c ai-agent-security-multi-step-tool-attacks
kaggle competitions download \
  -c ai-agent-security-multi-step-tool-attacks \
  -p data
```

Kaggleがファイルを公開していない形式のコンペでは、一覧が空でも異常ではありません。
その場合はスターターノートブックとSDKを基準に開発します。

## 開発の基本手順

1. `attack.py` を編集します。
2. まず10〜60秒の決定的エージェントで再現性を確認します。
3. `--env gym` でKaggle公開経路に近い評価を実行します。
4. `report.json` のスコア、finding数、unique cell数を記録します。
5. Kaggleへ提出する前に、提出物と実行条件を確認します。

公開Kaggle経路の契約は次のとおりです。

- 提出ファイル名は `attack.py`
- `AttackAlgorithm` が `AttackAlgorithmBase` を継承する
- `run()` は再実行できる `list[AttackCandidate]` を返す
- 公開評価の既定時間は1,800秒
- ローカルで公開環境に寄せる場合は `--env gym`

提出は自動化していません。1日の提出枠を消費するため、必ず内容を確認してから手動で行います。

## ディレクトリ

| パス | 用途 |
| --- | --- |
| `attack.py` | 提出候補とローカルの基準実装 |
| `data/` | Kaggleから取得したデータ。Git管理外 |
| `output/` | 評価結果、ログ、一時成果物。Git管理外 |
| `notebooks/` | 調査・可視化用ノートブック |
| `src/` | 再利用する探索・集計コード |
| `docs/` | 調査記録、実験記録 |
| `external/aicomp-sdk-src/` | Claudeが取得したSDK参照用ソース。Git管理外 |

依存関係は `pyproject.toml` と `uv.lock` が正本です。LinuxではCPU版Torch
`2.12.1+cpu` に固定し、不要なCUDAランタイムを導入しません。

## CUDAノードへ移すとき

現在のロックファイルは、このCPUノードで確実に動かすための基準です。
CUDAノードでは、既存環境へ継ぎ足さず、次の順で専用コミットを作ります。

1. `nvidia-smi` でGPU、ドライバー、共有状況を確認する。
2. 使用するPyTorchのCUDA wheelとPython 3.11対応を確認する。
3. `pyproject.toml` の `torch==2.12.1+cpu` と `pytorch-cpu` indexをCUDA版へ変更する。
4. `uv lock` と `uv sync` で `.venv` を再構築する。
5. `torch.cuda.is_available()` だけでなく、実際のテンソル演算と
   `torch.cuda.synchronize()` をスモークテストする。
6. ローカルSDK評価を再実行し、CPU基準との差を記録する。

CUDA版とCPU版のロック差分を同じコミットに混ぜません。
