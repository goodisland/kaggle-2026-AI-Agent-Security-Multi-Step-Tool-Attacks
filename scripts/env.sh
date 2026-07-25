#!/usr/bin/env bash

# このファイルは実行せず、プロジェクトルートで source scripts/env.sh する。
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

export UV_CACHE_DIR="${PROJECT_ROOT}/.cache/uv"
export KAGGLE_CONFIG_DIR="${PROJECT_ROOT}/.kaggle"

# 共有ノードを占有しない。プロセス並列と組み合わせる場合はさらに下げる。
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-8}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-8}"
export OPENBLAS_NUM_THREADS="${OPENBLAS_NUM_THREADS:-8}"
export NUMEXPR_NUM_THREADS="${NUMEXPR_NUM_THREADS:-8}"

mkdir -p "${UV_CACHE_DIR}" "${KAGGLE_CONFIG_DIR}"
unset PROJECT_ROOT
