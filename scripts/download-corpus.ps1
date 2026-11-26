# Downloads a dataset into the corpus/ folder at the root of the repository,
# where the application looks for it by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again.
#
# Usage: scripts/download-corpus.ps1 [dataset]
# Datasets: loogle (default)
# On macOS and Linux scripts/download-corpus.sh does the same.

param([string]$Dataset = 'loogle')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow

switch ($Dataset) {
    'loogle' {
        # LooGLE, long-dependency questions: long documents, each with questions,
        # answers and the sentences that support them. 135 MB. Licence CC BY-SA 4.0.
        $baseUrl = 'https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data'
        $files = [ordered]@{
            'longdep_qa.jsonl' = '6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624'
        }
    }
    default {
        throw "Unknown dataset '$Dataset'. Available: loogle"
    }
}

$targetDir = Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) 'corpus') $Dataset

function Get-Sha256($path) {
    (Get-FileHash -Path $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

New-Item -ItemType Directory -Force -Path $targetDir | Out-Null

foreach ($name in $files.Keys) {
    $expected = $files[$name]
    $target = Join-Path $targetDir $name

    if ((Test-Path $target) -and ((Get-Sha256 $target) -eq $expected)) {
        Write-Host "${name}: already downloaded"
        continue
    }

    Write-Host "${name}: downloading"
    Invoke-WebRequest -Uri "$baseUrl/$name" -OutFile $target

    if ((Get-Sha256 $target) -ne $expected) {
        Remove-Item $target
        throw "${name}: the downloaded file did not match its checksum and was deleted; run the script again"
    }
}

Write-Host "The dataset is in $targetDir"
