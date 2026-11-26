# Downloads datasets into the corpus/ folder at the root of the repository,
# where the application looks for them by default. The folder is ignored by git.
#
# Each dataset is taken at a fixed revision, and each file is checked against
# its SHA-256 so that everybody gets the same files. A file that is already
# there and correct is not downloaded again, so the script can be run again
# after an interruption and continues where it stopped.
#
# Usage: scripts/download-corpus.ps1 [dataset]
# Datasets: loogle (default), qasper, literaryqa, all
# On macOS and Linux scripts/download-corpus.sh does the same.

param([string]$Dataset = 'loogle')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow

$corpusDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'corpus'

# For each dataset: where its files are, and each file's path with its SHA-256.
$datasets = [ordered]@{
    # LooGLE: long documents, each with questions, answers and the sentences
    # that support them. Long-dependency questions need evidence from several
    # places in the document; short-dependency questions need one passage.
    # 334 MB. Licence CC BY-SA 4.0.
    'loogle' = @{
        BaseUrl = 'https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e/data'
        Files   = [ordered]@{
            'longdep_qa.jsonl'  = '6c047bc6e904e5fd632e44a2f2624d75e85fe0f871c6b74bcfffa918bf2f3624'
            'shortdep_qa.jsonl' = '8951521e8c8340a4e6aa5ffcb2e8f058cca154251915acf946e721fcf001e8c7'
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
    # Project Gutenberg addresses of those books. 6 MB. The books themselves,
    # 309 MB, are downloaded afterwards by Get-LiteraryQABooks.
    'literaryqa' = @{
        BaseUrl = 'https://huggingface.co/datasets/sapienzanlp/LiteraryQA/resolve/b67aa75bea6b5e0d2ecdc8eed2be7d9f676edbe1/literaryqa_annotations'
        Files   = [ordered]@{
            'train.jsonl'         = 'fc345f9b3d6d4a8ea21d996ffeebd2e45624e426c63f1b096008544329c58351'
            'validation.jsonl'    = 'fb7d1726ac063f4fc3e55a440e060cf95b2ed28cd5509b63c6f251b1518d2dcb'
            'test.jsonl'          = '54704a0f4fc309f1ce9e8998b2432e707301f0ab8e3e0f18d36b2271f7329497'
            'literaryqa_urls.tsv' = '61adc3009dd97d12b49f21022df834c6990ce6b1fc9387f4b4a770b18592c094'
        }
    }
}

function Get-Sha256($path) {
    (Get-FileHash -Path $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

# Downloads one file unless it is already there and correct.
# Returns $true after a download, $false when the file was already there.
function Get-File($target, $url, $expected, $label) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null

    if ((Test-Path $target) -and ((Get-Sha256 $target) -eq $expected)) {
        return $false
    }

    Write-Host "${label}: downloading"
    Invoke-WebRequest -Uri $url -OutFile $target

    if ((Get-Sha256 $target) -ne $expected) {
        Remove-Item $target
        throw "${label}: the downloaded file did not match its checksum and was deleted; run the script again"
    }
    return $true
}

function Get-Dataset($name) {
    $source = $datasets[$name]
    $targetDir = Join-Path $corpusDir $name

    foreach ($file in $source.Files.Keys) {
        $downloaded = Get-File (Join-Path $targetDir $file) "$($source.BaseUrl)/$file" $source.Files[$file] "$name/$file"
        if (-not $downloaded) { Write-Host "$name/${file}: already downloaded" }
    }

    if ($name -eq 'literaryqa') { Get-LiteraryQABooks $targetDir }

    Write-Host "$name is in $targetDir"
}

# The 650 LiteraryQA books, as plain text from a mirror of Project Gutenberg
# (gutenberg.org itself limits automated downloads). literaryqa-books.sha256
# lists, for each book, its checksum, its Gutenberg number and its file name on
# the mirror. Files are stored as <number>.txt, converted to UTF-8 when the
# mirror's copy is in Latin-1. Gutenberg sometimes corrects a book, so a book
# that no longer matches its checksum is kept, with a warning.
$mirror = 'https://www.mirrorservice.org/sites/ftp.ibiblio.org/pub/docs/books/gutenberg'

function Get-LiteraryQABooks($datasetDir) {
    $targetDir = Join-Path $datasetDir 'books'
    New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
    $strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
    $latin1 = [System.Text.Encoding]::GetEncoding('ISO-8859-1')

    foreach ($line in Get-Content (Join-Path $PSScriptRoot 'literaryqa-books.sha256')) {
        $expected, $bookId, $fileName = $line -split ' '
        $target = Join-Path $targetDir "$bookId.txt"
        if ((Test-Path $target) -and ((Get-Sha256 $target) -eq $expected)) { continue }

        # Book 12345 is in the folder 1/2/3/4/12345; books 1 to 9 are in 0/<number>.
        if ($bookId.Length -eq 1) { $folder = "0/$bookId" }
        else { $folder = (($bookId.Substring(0, $bookId.Length - 1).ToCharArray()) -join '/') + "/$bookId" }

        Write-Host "literaryqa/books/${bookId}.txt: downloading"
        $bytes = (Invoke-WebRequest -Uri "$mirror/$folder/$fileName" -UseBasicParsing).Content
        if ($bytes -is [string]) { $bytes = $latin1.GetBytes($bytes) }
        try { $text = $strictUtf8.GetString($bytes) } catch { $text = $latin1.GetString($bytes) }
        [System.IO.File]::WriteAllText($target, $text, (New-Object System.Text.UTF8Encoding($false)))

        if ((Get-Sha256 $target) -ne $expected) {
            Write-Warning "literaryqa/books/${bookId}.txt: differs from the recorded version; Gutenberg may have corrected it"
        }
    }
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
