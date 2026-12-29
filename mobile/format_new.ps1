#$files = Get-ChildItem lib -Recurse -File -Filter *.dart |
#        Where-Object {
#            $_.Name -ne 'generated_plugin_registrant.dart' -and
#                    $_.Name -notlike '*.g.dart' -and
#                    $_.Name -notlike '*.drift.dart'
#        }
#
#$needReformat = $false
#
#foreach ($f in $files) {
#    dart format --set-exit-if-changed $f.FullName
#    if ($LASTEXITCODE -ne 0) {
#        $needReformat = $true
#    }
#}
#
#if ($needReformat) { exit 1 } else { exit 0 }

$ErrorActionPreference = "Stop"

function Is-TargetDartFile([string]$path) {
    $normalizedPath = $path -replace '\\', '/'
    return (
        $normalizedPath -match '(^|/)lib/.*\.dart$' -and
        $normalizedPath -notmatch 'generated_plugin_registrant\.dart$' -and
        $normalizedPath -notmatch '\.g\.dart$' -and
        $normalizedPath -notmatch '\.drift\.dart$'
    )
}

# Берем все измененные tracked-файлы: staged + unstaged.
$staged = @(git diff --cached --name-only --diff-filter=ACMR -- lib)
$unstaged = @(git diff --name-only --diff-filter=ACMR -- lib)
$gitPrefix = (git rev-parse --show-prefix).Trim()
$gitFiles = @($staged + $unstaged) |
    Sort-Object -Unique |
    Where-Object { Is-TargetDartFile $_ }

Write-Host "Changed dart files: $($gitFiles.Count)"
if ($gitFiles.Count -eq 0) {
    Write-Host "Nothing to format."
    exit 0
}

$failed = $false
foreach ($gitPath in $gitFiles) {
    $localPath = $gitPath
    if ($gitPrefix -and $localPath.StartsWith($gitPrefix)) {
        $localPath = $localPath.Substring($gitPrefix.Length)
    }

    Write-Host "Formatting: $localPath"
    dart format $localPath
    if ($LASTEXITCODE -ne 0) {
        Write-Host "dart format failed: $localPath"
        $failed = $true
        continue
    }

#    Write-Host "Applying fixes: $localPath"
#    dart fix --apply $localPath
#    if ($LASTEXITCODE -ne 0) {
#        Write-Host "dart fix failed: $localPath"
#        $failed = $true
#        continue
#    }

    # Возвращаем файл в индекс после форматирования, чтобы коммит включал результат.
    git add -- $localPath
    if ($LASTEXITCODE -ne 0) {
        Write-Host "git add failed: $localPath"
        $failed = $true
    }
}

if ($failed) {
    Write-Host "Formatting failed."
    exit 1
}

Write-Host "Formatting done and files re-staged."
exit 0
