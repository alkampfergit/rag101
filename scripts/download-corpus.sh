#!/usr/bin/env bash
# Downloads a dataset into the corpus/ folder at the root of the repository,
# where the application looks for it by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again.
#
# Usage: scripts/download-corpus.sh [dataset]
# Datasets: loogle (default)
# On Windows use scripts/download-corpus.ps1, which does the same.

set -euo pipefail

DATASET="${1:-loogle}"

case "$DATASET" in
  loogle)
    # LooGLE, long-dependency questions: long documents, each with questions,
    # answers and the sentences that support them. 135 MB. Licence CC BY-SA 4.0.
    BASE_URL="https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data"
    FILES="
longdep_qa.jsonl 6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624
"
    ;;
  *)
    echo "Unknown dataset '$DATASET'. Available: loogle" >&2
    exit 1
    ;;
esac

TARGET_DIR="$(cd "$(dirname "$0")/.." && pwd)/corpus/$DATASET"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 "$1" | cut -d ' ' -f 1
  fi
}

mkdir -p "$TARGET_DIR"

echo "$FILES" | while read -r name expected; do
  [ -z "$name" ] && continue
  target="$TARGET_DIR/$name"

  if [ -f "$target" ] && [ "$(sha256_of "$target")" = "$expected" ]; then
    echo "$name: already downloaded"
    continue
  fi

  # An interrupted download is continued from where it stopped.
  echo "$name: downloading"
  curl --location --fail --retry 3 --continue-at - --output "$target" "$BASE_URL/$name"

  if [ "$(sha256_of "$target")" != "$expected" ]; then
    rm "$target"
    echo "$name: the downloaded file did not match its checksum and was deleted; run the script again" >&2
    exit 1
  fi
done

echo "The dataset is in $TARGET_DIR"
