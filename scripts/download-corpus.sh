#!/usr/bin/env bash
# Downloads datasets into the corpus/ folder at the root of the repository,
# where the application looks for them by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again, so the script can be run again
# after an interruption and continues where it stopped.
#
# Usage: scripts/download-corpus.sh [dataset]
# Datasets: loogle (default), qasper, literaryqa, all
# On Windows use scripts/download-corpus.ps1, which does the same.

set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
CORPUS_DIR="$(dirname "$SCRIPTS_DIR")/corpus"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 "$1" | cut -d ' ' -f 1
  fi
}

# Downloads one file unless it is already there and correct.
# Returns 0 when the file was already there, 1 after a download.
download_file() {
  local target="$1" url="$2" expected="$3" label="$4"
  mkdir -p "$(dirname "$target")"

  if [ -f "$target" ] && [ "$(sha256_of "$target")" = "$expected" ]; then
    return 0
  fi

  echo "$label: downloading"
  rm -f "$target"
  curl --silent --show-error --location --fail --retry 5 --retry-delay 10 --output "$target" "$url"

  if [ "$(sha256_of "$target")" != "$expected" ]; then
    rm "$target"
    echo "$label: the downloaded file did not match its checksum and was deleted; run the script again" >&2
    exit 1
  fi
  return 1
}

# Sets BASE_URL and FILES for a dataset. FILES has one line per file:
# its path and its SHA-256.
describe() {
  case "$1" in
    loogle)
      # LooGLE: long documents, each with questions, answers and the sentences
      # that support them. Long-dependency questions need evidence from several
      # places in the document; short-dependency questions need one passage.
      # 334 MB. Licence CC BY-SA 4.0.
      BASE_URL="https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data"
      FILES="
longdep_qa.jsonl  6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624
shortdep_qa.jsonl 8951521e8c8340a4e6aa5ffcb2e8f058cca154251915acf946e721fcf001e8c7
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
      # Project Gutenberg addresses of those books. 6 MB. The books themselves,
      # 309 MB, are downloaded afterwards by download_literaryqa_books.
      BASE_URL="https://huggingface.co/datasets/sapienzanlp/LiteraryQA/resolve/b67aa75bea6b5e0d2ecdc8eed2be7d9f676edbe1/literaryqa_annotations"
      FILES="
train.jsonl         fc345f9b3d6d4a8ea21d996ffeebd2e45624e426c63f1b096008544329c58351
validation.jsonl    fb7d1726ac063f4fc3e55a440e060cf95b2ed28cd5509b63c6f251b1518d2dcb
test.jsonl          54704a0f4fc309f1ce9e8998b2432e707301f0ab8e3e0f18d36b2271f7329497
literaryqa_urls.tsv 61adc3009dd97d12b49f21022df834c6990ce6b1fc9387f4b4a770b18592c094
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
    download_file "$target_dir/$name" "$BASE_URL/$name" "$expected" "$dataset/$name" \
      && echo "$dataset/$name: already downloaded"
  done

  if [ "$dataset" = "literaryqa" ]; then
    download_literaryqa_books "$target_dir"
  fi

  echo "$dataset is in $target_dir"
}

# The 650 LiteraryQA books, as plain text from a mirror of Project Gutenberg
# (gutenberg.org itself limits automated downloads). literaryqa-books.sha256
# lists, for each book, its checksum, its Gutenberg number and its file name on
# the mirror. Files are stored as <number>.txt, converted to UTF-8 when the
# mirror's copy is in Latin-1. Gutenberg sometimes corrects a book, so a book
# that no longer matches its checksum is kept, with a warning.
MIRROR="https://www.mirrorservice.org/sites/ftp.ibiblio.org/pub/docs/books/gutenberg"

download_literaryqa_books() {
  local target_dir="$1/books"
  mkdir -p "$target_dir"

  while read -r expected book_id file_name; do
    target="$target_dir/$book_id.txt"
    if [ -f "$target" ] && [ "$(sha256_of "$target")" = "$expected" ]; then
      continue
    fi

    # Book 12345 is in the folder 1/2/3/4/12345; books 1 to 9 are in 0/<number>.
    if [ "${#book_id}" -eq 1 ]; then
      folder="0/$book_id"
    else
      folder="$(echo "${book_id%?}" | sed 's#.#&/#g')$book_id"
    fi

    echo "literaryqa/books/$book_id.txt: downloading"
    curl --silent --show-error --location --fail --retry 5 --output "$target.part" "$MIRROR/$folder/$file_name"
    if iconv -f UTF-8 -t UTF-8 "$target.part" >/dev/null 2>&1; then
      mv "$target.part" "$target"
    else
      iconv -f LATIN1 -t UTF-8 "$target.part" > "$target"
      rm "$target.part"
    fi

    if [ "$(sha256_of "$target")" != "$expected" ]; then
      echo "literaryqa/books/$book_id.txt: differs from the recorded version; Gutenberg may have corrected it" >&2
    fi
  done < "$SCRIPTS_DIR/literaryqa-books.sha256"
}

DATASET="${1:-loogle}"

if [ "$DATASET" = "all" ]; then
  for dataset in loogle qasper literaryqa; do
    download "$dataset"
  done
else
  download "$DATASET"
fi
