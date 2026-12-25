# 用本地 OAuth 凭据构建 APK（secret 不写进仓库）
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $PSScriptRoot 'oauth.local.env'
if (-not (Test-Path $envFile)) {
    throw "缺少 $envFile，先写入 GITHUB_CLIENT_ID / GITHUB_CLIENT_SECRET"
}
$vars = @{}
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^\s*([A-Z_]+)\s*=\s*(.+)\s*$') { $vars[$matches[1]] = $matches[2].Trim() }
}
$secret = $vars['GITHUB_CLIENT_SECRET']
$id = $vars['GITHUB_CLIENT_ID']
if (-not $secret -or -not $id) { throw 'oauth.local.env 里缺少 GITHUB_CLIENT_ID 或 GITHUB_CLIENT_SECRET' }

$env:PUB_HOSTED_URL = 'https://pub.flutter-io.cn'
$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'

Push-Location $root
try {
    & flutter build apk --debug `
        "--dart-define=GITHUB_CLIENT_ID=$id" `
        "--dart-define=GITHUB_CLIENT_SECRET=$secret"
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'dist') | Out-Null
    Copy-Item (Join-Path $root 'build\app\outputs\flutter-apk\app-debug.apk') `
        (Join-Path $root 'dist\openhub-debug.apk') -Force
    Write-Host '已输出 dist\openhub-debug.apk'
} finally {
    Pop-Location
}
