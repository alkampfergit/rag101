# Downloads datasets into the corpus/ folder at the root of the repository,
# where the application looks for them by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again.
#
# Usage: scripts/download-corpus.ps1 [dataset]
# Datasets: loogle (default), qasper, literaryqa, all
# On macOS and Linux scripts/download-corpus.sh does the same.

param([string]$Dataset = 'loogle')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow

$corpusDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'corpus'

# For each dataset: where its files are, and each file's path with its
# SHA-256, or '-' when the checksum is not known yet.
$datasets = [ordered]@{
    # LooGLE, long-dependency questions: long documents, each with questions,
    # answers and the sentences that support them. 135 MB. Licence CC BY-SA 4.0.
    'loogle' = @{
        BaseUrl = 'https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data'
        Files   = [ordered]@{
            'longdep_qa.jsonl' = '6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624'
        }
    }
    # QASPER: scientific papers with questions, answers and the paragraphs
    # that support them. 26 MB, as Parquet. Licence CC BY 4.0.
    'qasper' = @{
        BaseUrl = 'https://huggingface.co/datasets/allenai/qasper/resolve/06806e4608976fc2fac0a090ac425d5b2b29caf4/qasper'
        Files   = [ordered]@{
            'train/0000.parquet'      = '9af08092ee26c4f700202c1f90d1592b662926f23f3a308a10ff0a53345e37fe'
            'validation/0000.parquet' = '089781b91c337d348dd9e8b57cc8adc100ed2d9cab84a6127402bcccf1559222'
            'test/0000.parquet'       = '206d05a86672dc330a47de4ff95eb0042d5ce0c74a84885bc3d15c36ae67b86e'
        }
    }
    # LiteraryQA: questions and answers about whole books, and the list of
    # Project Gutenberg addresses of those books. 6 MB. The books themselves
    # are NOT downloaded by this script.
    'literaryqa' = @{
        BaseUrl = 'https://huggingface.co/datasets/sapienzanlp/LiteraryQA/resolve/b67aa75bea6b5e0d2ecdc8eed2be7d9f676edbe1/literaryqa_annotations'
        Files   = [ordered]@{
            'train.jsonl'         = '-'
            'validation.jsonl'    = '-'
            'test.jsonl'          = '-'
            'literaryqa_urls.tsv' = '-'
        }
    }
}

function Get-Sha256($path) {
    (Get-FileHash -Path $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Dataset($name) {
    $source = $datasets[$name]
    $targetDir = Join-Path $corpusDir $name

    foreach ($file in $source.Files.Keys) {
        $expected = $source.Files[$file]
        $target = Join-Path $targetDir $file
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null

        if ((Test-Path $target) -and (($expected -eq '-') -or ((Get-Sha256 $target) -eq $expected))) {
            Write-Host "$name/${file}: already downloaded"
            continue
        }

        Write-Host "$name/${file}: downloading"
        Invoke-WebRequest -Uri "$($source.BaseUrl)/$file" -OutFile $target

        if ($expected -eq '-') {
            Write-Host "$name/${file}: no checksum recorded yet; SHA-256 is $(Get-Sha256 $target)"
        }
        elseif ((Get-Sha256 $target) -ne $expected) {
            Remove-Item $target
            throw "$name/${file}: the downloaded file did not match its checksum and was deleted; run the script again"
        }
    }

    Write-Host "$name is in $targetDir"
}

if ($Dataset -eq 'all') {
    foreach ($name in $datasets.Keys) { Get-Dataset $name }
}
elseif ($datasets.Contains($Dataset)) {
    Get-Dataset $Dataset
}
else {
    throw "Unknown dataset '$Dataset'. Available: $($datasets.Keys -join ', '), all"
}
