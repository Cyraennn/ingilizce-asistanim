# Release APK derler ve proje kökündeki dist/ klasörüne kopyalar; -Kur verilirse telefona kurar.
# Anahtar: OPENROUTER_API_KEY ortam değişkeni, yoksa proje kökündeki .openrouter_anahtar (gitignore'da).
param([switch]$Kur)
$ErrorActionPreference = 'Stop'
$kok = Split-Path -Parent $PSScriptRoot
$anahtar = $env:OPENROUTER_API_KEY
$dosya = Join-Path $kok '.openrouter_anahtar'
if (-not $anahtar -and (Test-Path $dosya)) { $anahtar = (Get-Content $dosya -Raw).Trim() }
if (-not $anahtar) { Write-Error "Anahtar yok: $dosya dosyasına sk-or-... anahtarını yaz." }

Push-Location $kok
try {
    flutter build apk --release --target-platform android-arm64 "--dart-define=OPENROUTER_API_KEY=$anahtar"
    if ($LASTEXITCODE -ne 0) { throw "flutter build başarısız ($LASTEXITCODE)" }
} finally { Pop-Location }

$hedefKlasor = Join-Path $kok 'dist'
New-Item -ItemType Directory -Force $hedefKlasor | Out-Null
$hedef = Join-Path $hedefKlasor 'IngilizceAsistani.apk'
Copy-Item (Join-Path $kok 'build\app\outputs\flutter-apk\app-release.apk') $hedef -Force
Write-Host "Hazır: $hedef"
if ($Kur) { adb install -r $hedef }
