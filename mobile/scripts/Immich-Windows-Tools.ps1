<#
Для полной генерации
.\scripts\Immich-Windows-Tools.ps1 -Action Refresh

.SYNOPSIS
Настройка окружения и запуск отдельных задач Immich Mobile в Windows.

.DESCRIPTION
Добавляет Flutter из .fvm\flutter_sdk\bin, NASM и Cargo в PATH текущего
процесса. Все действия проверяют наличие Flutter и NASM, выводят их версии
и выполняются из каталога MobilePath. Исходный рабочий каталог восстанавливается.
Все действия, кроме Check, также инициализируют MSVC через vcvars64.bat.

.PARAMETER Action
Check (по умолчанию): запускает flutter.bat --version и nasm.exe -v,
выводит содержимое .fvmrc. Не инициализирует MSVC и не запускает генерацию.

Environment: подготавливает PATH и окружение MSVC без установки зависимостей
и генерации. Для использования окружения в текущей сессии PowerShell
запускайте через dot-sourcing: . .\scripts\Immich-Windows-Tools.ps1 -Action Environment

Refresh: выполняет flutter pub get в packages\ui и mobile, затем по порядку
запускает задачи codegen:drift:migration, codegen:drift:schema, codegen:dart,
Pigeon и задачи i18n:keys, i18n:loader. Обновляет зависимости и генерируемые файлы.

Pigeon: запускает dart.bat run scripts/run_pigeon.dart для генерации
платформенных интерфейсов. flutter pub get отдельно не выполняется.

Translations: запускает задачи //mobile:i18n:keys и //mobile:i18n:loader
для генерации ключей и загрузчика переводов.

Ui: выполняет только flutter.bat pub get в packages\ui после настройки
окружения. Не запускает генерацию или предварительный просмотр UI.

.PARAMETER MobilePath
Путь к каталогу mobile. По умолчанию:
C:\Users\Admin\StudioProjects\immich\mobile

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1
Проверить Flutter, NASM и требования .fvmrc (действие Check).

.EXAMPLE
. .\scripts\Immich-Windows-Tools.ps1 -Action Environment
Подготовить окружение текущей сессии PowerShell, включая MSVC.

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1 -Action Refresh
Обновить зависимости и выполнить перечисленные задачи генерации.

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1 -Action Pigeon
Сгенерировать платформенные интерфейсы через scripts/run_pigeon.dart.

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1 -Action Translations
Сгенерировать ключи и загрузчик переводов.

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1 -Action Ui
Обновить зависимости пакета packages\ui.

.EXAMPLE
.\scripts\Immich-Windows-Tools.ps1 -Action Check -MobilePath 'D:\Projects\immich\mobile'
Проверить окружение для другой копии проекта.

.NOTES
Примеры рассчитаны на запуск из каталога mobile.
Справка: Get-Help .\scripts\Immich-Windows-Tools.ps1 -Full
Задачи mise вызываются с run --skip-tools --skip-deps: необходимые инструменты
и зависимости задач должны быть подготовлены заранее, mise должен быть в PATH.
NASM ожидается в $env:LOCALAPPDATA\mise\installs\conda-nasm\2.16.03\Library\bin.
MSVC ищется через Visual Studio Installer\vswhere.exe в ${env:ProgramFiles(x86)}.
Генерация OpenAPI и native FFI в этот скрипт не включена.
При ошибке команды выполнение прекращается; сделанные изменения не откатываются.
#>

param(
    [ValidateSet('Check', 'Environment', 'Refresh', 'Pigeon', 'Translations', 'Ui')]
    [string] $Action = 'Check',
    [string] $MobilePath = 'C:\Users\Admin\StudioProjects\immich\mobile'
)

$ErrorActionPreference = 'Stop'
$mobile = (Resolve-Path -LiteralPath $MobilePath).Path
$flutterBin = Join-Path $mobile '.fvm\flutter_sdk\bin'
$nasmBin = Join-Path $env:LOCALAPPDATA 'mise\installs\conda-nasm\2.16.03\Library\bin'
$cargoBin = Join-Path $env:USERPROFILE '.cargo\bin'
foreach ($item in @((Join-Path $flutterBin 'flutter.bat'), (Join-Path $nasmBin 'nasm.exe'))) {
    if (-not (Test-Path -LiteralPath $item)) { throw "Missing $item. Install the project SDK/tool and retry." }
}
$env:Path = "$flutterBin;$nasmBin;$cargoBin;$env:Path"

function Invoke-ImmichCommand {
    param([string] $Executable, [string[]] $Arguments)
    Write-Host "> $Executable $($Arguments -join ' ')"
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable failed with exit code $LASTEXITCODE" }
}

function Initialize-ImmichMsvc {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) { throw 'Visual Studio Installer / vswhere not found.' }
    $installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (-not $installation) { throw 'MSVC C++ build tools not found.' }
    $vcvars = Join-Path $installation 'VC\Auxiliary\Build\vcvars64.bat'
    if (-not (Test-Path -LiteralPath $vcvars)) { throw "Missing $vcvars" }
    $lines = & $env:ComSpec /d /c "call ""$vcvars"" >nul && set"
    if ($LASTEXITCODE -ne 0) { throw 'Failed to initialize MSVC environment.' }
    foreach ($line in $lines) {
        if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
    }
    $env:Path = "$flutterBin;$nasmBin;$cargoBin;$env:Path"
}

function Invoke-ImmichMiseTask {
    param([string] $Task)
    Invoke-ImmichCommand 'mise' @('run', '--skip-tools', '--skip-deps', $Task)
}

Push-Location $mobile
try {
    Write-Host "Project: $mobile"
    Invoke-ImmichCommand 'flutter.bat' @('--version')
    Invoke-ImmichCommand 'nasm.exe' @('-v')
    if ($Action -eq 'Check') {
        Write-Host 'Project requirements (.fvmrc):'
        Get-Content -LiteralPath (Join-Path $mobile '.fvmrc')
        Write-Host 'For MSVC initialization use -Action Environment or Refresh.'
        return
    }
    Initialize-ImmichMsvc
    if ($Action -eq 'Environment') {
        Write-Host 'Environment configured for this PowerShell process when dot-sourced.'
        return
    }
    if ($Action -in @('Refresh', 'Ui')) {
        Push-Location (Join-Path $mobile 'packages\ui')
        try { Invoke-ImmichCommand 'flutter.bat' @('pub', 'get') } finally { Pop-Location }
    }
    if ($Action -eq 'Refresh') {
        Invoke-ImmichCommand 'flutter.bat' @('pub', 'get')
        Invoke-ImmichMiseTask '//mobile:codegen:drift:migration'
        Invoke-ImmichMiseTask '//mobile:codegen:drift:schema'
        Invoke-ImmichMiseTask '//mobile:codegen:dart'
    }
    if ($Action -in @('Refresh', 'Pigeon')) {
        Invoke-ImmichCommand 'dart.bat' @('run', 'scripts/run_pigeon.dart')
    }
    if ($Action -in @('Refresh', 'Translations')) {
        Invoke-ImmichMiseTask '//mobile:i18n:keys'
        Invoke-ImmichMiseTask '//mobile:i18n:loader'
    }
    Write-Host 'Completed. OpenAPI generation and native FFI generation are not included.'
} finally { Pop-Location }
