#!/usr/bin/env bash
# Downloads datasets into the corpus/ folder at the root of the repository,
# where the application looks for them by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again.
#
# Usage: scripts/download-corpus.sh [dataset]
# Datasets: loogle (default), qasper, literaryqa, all
# On Windows use scripts/download-corpus.ps1, which does the same.

set -euo pipefail

CORPUS_DIR="$(cd "$(dirname "$0")/.." && pwd)/corpus"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 "$1" | cut -d ' ' -f 1
  fi
}

# Sets BASE_URL and FILES for a dataset. FILES has one line per file:
# its path and its SHA-256, or "-" when the checksum is not known yet.
describe() {
  case "$1" in
    loogle)
      # LooGLE, long-dependency questions: long documents, each with questions,
      # answers and the sentences that support them. 135 MB. Licence CC BY-SA 4.0.
      BASE_URL="https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data"
      FILES="
longdep_qa.jsonl 6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624
"
      ;;
    qasper)
      # QASPER: scientific papers with questions, answers and the paragraphs
      # that support them. 26 MB, as Parquet. Licence CC BY 4.0.
      BASE_URL="https://huggingface.co/datasets/allenai/qasper/resolve/06806e4608976fc2fac0a090ac425d5b2b29caf4/qasper"
      FILES="
train/0000.parquet      9af08092ee26c4f700202c1f90d1592b662926f23f3a308a10ff0a53345e37fe
validation/0000.parquet 089781b91c337d348dd9e8b57cc8adc100ed2d9cab84a6127402bcccf1559222
test/0000.parquet       206d05a86672dc330a47de4ff95eb0042d5ce0c74a84885bc3d15c36ae67b86e
"
      ;;
    literaryqa)
      # LiteraryQA: questions and answers about whole books, and the list of
      # Project Gutenberg addresses of those books. 6 MB. The books themselves
      # are NOT downloaded by this script.
      BASE_URL="https://huggingface.co/datasets/sapienzanlp/LiteraryQA/resolve/b67aa75bea6b5e0d2ecdc8eed2be7d9f676edbe1/literaryqa_annotations"
      FILES="
train.jsonl         -
validation.jsonl    -
test.jsonl          -
literaryqa_urls.tsv -
"
      ;;
    *)
      echo "Unknown dataset '$1'. Available: loogle, qasper, literaryqa, all" >&2
      exit 1
      ;;
  esac
}

download() {
  local dataset="$1"
  describe "$dataset"
  local target_dir="$CORPUS_DIR/$dataset"

  echo "$FILES" | while read -r name expected; do
    [ -z "$name" ] && continue
    target="$target_dir/$name"
    mkdir -p "$(dirname "$target")"

    if [ -f "$target" ]; then
      if [ "$expected" = "-" ] || [ "$(sha256_of "$target")" = "$expected" ]; then
        echo "$dataset/$name: already downloaded"
        continue
      fi
    fi

    # An interrupted download is continued from where it stopped.
    echo "$dataset/$name: downloading"
    curl --location --fail --retry 3 --continue-at - --output "$target" "$BASE_URL/$name"

    if [ "$expected" = "-" ]; then
      echo "$dataset/$name: no checksum recorded yet; SHA-256 is $(sha256_of "$target")"
    elif [ "$(sha256_of "$target")" != "$expected" ]; then
      rm "$target"
      echo "$dataset/$name: the downloaded file did not match its checksum and was deleted; run the script again" >&2
      exit 1
    fi
  done

  echo "$dataset is in $target_dir"
}

DATASET="${1:-loogle}"

if [ "$DATASET" = "all" ]; then
  for dataset in loogle qasper literaryqa; do
    download "$dataset"
  done
else
  download "$DATASET"
fi
