$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$envFile = Join-Path $here ".env"
$zoteroCandidates = @(
  "C:\Program Files\Zotero\zotero.exe",
  "$env:LOCALAPPDATA\Programs\Zotero\zotero.exe"
)
$zotero = $zoteroCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not (Test-Path $envFile)) {
  throw ".env 파일이 없습니다: $envFile"
}
if (-not $zotero) {
  throw "Zotero를 찾을 수 없습니다. C:\Program Files\Zotero\zotero.exe 를 확인하세요."
}

Get-Content -Path $envFile -Encoding UTF8 | ForEach-Object {
  $line = $_.Trim()
  if (-not $line -or $line.StartsWith("#")) { return }
  $eq = $line.IndexOf("=")
  if ($eq -lt 1) { return }
  $name = $line.Substring(0, $eq).Trim()
  $value = $line.Substring($eq + 1).Trim().Trim('"').Trim("'")
  if ($name) {
    Set-Item -Path ("Env:{0}" -f $name) -Value $value
  }
}

$running = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -match "^zotero" }
if ($running) {
  Write-Host "이미 실행 중인 Zotero가 있습니다. 종료한 뒤 이 파일로 다시 열어 주세요."
  exit 1
}

Start-Process -FilePath $zotero
Write-Host "Zotero를 .env 키와 함께 시작했습니다."
