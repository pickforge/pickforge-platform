# https://pickforge.dev/review-tutor/install.ps1
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Review Tutor requires 64-bit Windows.' }
    $asset = 'review-tutor-win32-x64.exe'
    $page = 1
    do {
        $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/pickforge/pickforge-platform/releases?per_page=100&page=$page"
        $release = $releases | Where-Object {
            -not $_.draft -and -not $_.prerelease -and $_.tag_name -cmatch '^v-review-tutor-\d+\.\d+\.\d+$'
        } | Sort-Object { [version]($_.tag_name -replace '^v-review-tutor-', '') } -Descending | Select-Object -First 1
        $page++
    } while (-not $release -and $releases.Count -eq 100)
    if (-not $release) { throw 'No published Review Tutor release found.' }
    $tag = $release.tag_name
    $url = "https://github.com/pickforge/pickforge-platform/releases/download/$tag/$asset"
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    $file = Join-Path $tmp $asset
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "$url.sha256" -OutFile "$file.sha256"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $file
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
        if ((Get-Content -LiteralPath "$file.sha256" -Raw).Trim() -ne "$hash  $asset") {
            throw 'Review Tutor SHA-256 mismatch.'
        }
        if ((& $file --version) -ne ($tag -replace '^v-review-tutor-', '')) {
            throw 'Review Tutor version mismatch.'
        }
        & $file --install
        if ($LASTEXITCODE -ne 0) { throw 'Review Tutor installation failed.' }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}
