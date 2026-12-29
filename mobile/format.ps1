# format.ps1
$files = Get-ChildItem -Recurse -File lib -Include *.dart |
  Where-Object { $_.Name -notmatch '(^generated_plugin_registrant\.dart$)|(\.g\.dart$)|(\.drift\.dart$)' }

$exitCode = 0

foreach ($f in $files) {
  # --output=none чтобы в CI не переписывать файлы, только проверять.
  & fvm dart format --set-exit-if-changed --output=none $f.FullName
  if ($LASTEXITCODE -ne 0) { $exitCode = 1 }
}

exit $exitCode
