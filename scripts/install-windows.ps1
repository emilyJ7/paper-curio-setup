#Requires -Version 5.1
<#
.SYNOPSIS
  다른 Windows PC에 Paper Curio + paper-curation + Google Drive 연동을 재설치합니다.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\install-windows.ps1
  powershell -ExecutionPolicy Bypass -File .\scripts\install-windows.ps1 -DriveRoot "G:\내 드라이브\paper_curio"
#>
param(
  [string]$DriveRoot = "",
  [string]$PaperCurationDir = "",
  [string]$Email = "emily.jeon0721@gmail.com"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
if (-not $DriveRoot) { $DriveRoot = $RepoRoot }
if (-not $PaperCurationDir) { $PaperCurationDir = Join-Path $env:USERPROFILE "paper-curation" }

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

Write-Host "DriveRoot           = $DriveRoot"
Write-Host "PaperCurationDir    = $PaperCurationDir"
Write-Host "Windows user        = $env:USERNAME"

# --- Zotero ---
Write-Step "Zotero 확인"
$zoteroExe = @(
  "C:\Program Files\Zotero\zotero.exe",
  "$env:LOCALAPPDATA\Programs\Zotero\zotero.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $zoteroExe) {
  throw "Zotero가 없습니다. https://www.zotero.org/download/ 에서 Zotero 9를 설치한 뒤 다시 실행하세요."
}
Write-Host "Zotero: $zoteroExe"

$profilesIni = Join-Path $env:APPDATA "Zotero\Zotero\profiles.ini"
if (-not (Test-Path $profilesIni)) {
  throw "Zotero 프로필이 없습니다. Zotero를 한 번 실행해 프로필을 만든 뒤 종료하고 다시 실행하세요."
}
$profileRel = (Select-String -Path $profilesIni -Pattern "^Path=" | Select-Object -First 1).Line -replace "^Path=", ""
$profileDir = Join-Path (Join-Path $env:APPDATA "Zotero\Zotero") $profileRel
Write-Host "Profile: $profileDir"

$running = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "^zotero" }
if ($running) {
  throw "Zotero가 실행 중입니다. 종료한 뒤 설치 스크립트를 다시 실행하세요."
}

# --- conda / py312 ---
Write-Step "Python 3.12 (conda env py312)"
$condaCandidates = @(
  "$env:USERPROFILE\miniforge3\Scripts\conda.exe",
  "$env:USERPROFILE\miniconda3\Scripts\conda.exe",
  "$env:USERPROFILE\anaconda3\Scripts\conda.exe",
  "$env:LOCALAPPDATA\miniforge3\Scripts\conda.exe"
)
$conda = $condaCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $conda) { throw "conda가 없습니다. miniforge3를 설치한 뒤 다시 실행하세요." }

$py312 = Join-Path (Split-Path (Split-Path $conda)) "envs\py312\python.exe"
if (-not (Test-Path $py312)) {
  Write-Host "conda env py312 생성 중..."
  & $conda create -n py312 -c conda-forge python=3.12 pip -y
}
if (-not (Test-Path $py312)) { throw "py312 python.exe를 만들지 못했습니다." }
Write-Host "Python: $py312"

# --- paper-curation ---
Write-Step "paper-curation 클론"
if (-not (Test-Path (Join-Path $PaperCurationDir "pipeline"))) {
  git clone --depth 1 https://github.com/jehyunlee/paper-curation.git $PaperCurationDir
} else {
  Write-Host "이미 있습니다: $PaperCurationDir"
}

Write-Step "paper-curation 의존성"
$env:PYTHONUTF8 = "1"
& $py312 -m pip install -r (Join-Path $PaperCurationDir "requirements.txt")

# --- Drive folders + symlink ---
Write-Step "Google Drive 출력 폴더"
$papersDrive = Join-Path $DriveRoot "docs\papers"
$attachDrive = Join-Path $DriveRoot "zotero-attachments"
New-Item -ItemType Directory -Force -Path $papersDrive | Out-Null
New-Item -ItemType Directory -Force -Path $attachDrive | Out-Null

$papersLink = Join-Path $PaperCurationDir "docs\papers"
if (Test-Path $papersLink) {
  $item = Get-Item $papersLink -Force
  if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    Write-Host "심볼릭 링크 유지: $papersLink"
  } else {
    Write-Host "경고: $papersLink 가 이미 일반 폴더입니다. Drive 링크는 건너뜁니다."
  }
} else {
  cmd /c "mklink /D `"$papersLink`" `"$papersDrive`""
}

# --- plugin ---
Write-Step "Paper Curio 플러그인"
$xpi = Join-Path $DriveRoot "plugins\paper-curio.xpi"
if (-not (Test-Path $xpi)) {
  New-Item -ItemType Directory -Force -Path (Join-Path $DriveRoot "plugins") | Out-Null
  Invoke-WebRequest -Uri "https://github.com/jehyunlee/paper-curio/releases/download/v0.9.2/paper-curio.xpi" -OutFile $xpi -UseBasicParsing
}
$extDir = Join-Path $profileDir "extensions"
$unpacked = Join-Path $extDir "paper-curio@jehyun.lee"
New-Item -ItemType Directory -Force -Path $extDir | Out-Null
if (Test-Path $unpacked) { Remove-Item -Recurse -Force $unpacked }
New-Item -ItemType Directory -Force -Path $unpacked | Out-Null
$zip = Join-Path $env:TEMP "paper-curio.zip"
Copy-Item -Force $xpi $zip
Expand-Archive -Path $zip -DestinationPath $unpacked -Force
Remove-Item $zip -ErrorAction SilentlyContinue
Write-Host "플러그인 풀림: $unpacked"

# --- user.js ---
Write-Step "Zotero user.js"
$driveJs = $DriveRoot.Replace("\", "\\")
$pcJs = $PaperCurationDir.Replace("\", "\\")
$pyJs = $py312.Replace("\", "\\")
$attachJs = $attachDrive.Replace("\", "\\")
$emailJs = $Email
$userJs = Join-Path $profileDir "user.js"
@(
  "user_pref(`"xpinstall.signatures.required`", false);",
  "user_pref(`"extensions.autoDisableScopes`", 0);",
  "user_pref(`"extensions.enabledScopes`", 15);",
  "user_pref(`"extensions.startupScanScopes`", 15);",
  "user_pref(`"extensions.zotero.papercurio.enable`", true);",
  "user_pref(`"extensions.zotero.papercurio.PAPER_CURATION_ROOT`", `"$pcJs`");",
  "user_pref(`"extensions.zotero.papercurio.OUTPUT_FALLBACK_DIR`", `"$driveJs`");",
  "user_pref(`"extensions.zotero.papercurio.PYTHON_PATH`", `"$pyJs`");",
  "user_pref(`"extensions.zotero.papercurio.CHAT_LANG`", `"ko`");",
  "user_pref(`"extensions.zotero.papercurio.CHAT_MAX_TOKENS`", 32000);",
  "user_pref(`"extensions.zotero.papercurio.OVERWRITE_EXISTING`", false);",
  "user_pref(`"extensions.zotero.papercurio.COMPARE_IMAGE`", true);",
  "user_pref(`"extensions.zotero.papercurio.OPENALEX_EMAIL`", `"$emailJs`");",
  "user_pref(`"extensions.zotero.papercurio.ANTHROPIC_MODEL`", `"claude-sonnet-5`");",
  "user_pref(`"extensions.zotero.papercurio.OPENAI_MODEL`", `"gpt-5`");",
  "user_pref(`"extensions.zotero.papercurio.GEMINI_MODEL`", `"gemini-3.1-pro-preview`");",
  "user_pref(`"extensions.zotero.baseAttachmentPath`", `"$attachJs`");",
  "user_pref(`"extensions.zotero.saveRelativeAttachmentPath`", true);"
) | Set-Content -Path $userJs -Encoding UTF8
Write-Host "wrote $userJs"

# --- paper-curation config.json ---
Write-Step "paper-curation config.json"
$cfgPath = Join-Path $PaperCurationDir "config.json"
$zoteroData = Join-Path $env:USERPROFILE "Zotero"
$hostName = $env:COMPUTERNAME
$cfg = [ordered]@{
  zotero = [ordered]@{
    email = $Email
    collections = [ordered]@{ agents = "agents" }
    pdf_dir = $zoteroData
    pdf_dir_by_host = [ordered]@{ $hostName = $zoteroData }
    pdf_dir_candidates = @($zoteroData, $attachDrive)
  }
  unpaywall_email = $Email
}
$cfg | ConvertTo-Json -Depth 6 | Set-Content -Path $cfgPath -Encoding UTF8
Write-Host "wrote $cfgPath"

# --- Zotero data dir helpers ---
Write-Step "Zotero 데이터 폴더 헬퍼"
$zoteroData = Join-Path $env:USERPROFILE "Zotero"
New-Item -ItemType Directory -Force -Path $zoteroData | Out-Null
$envExample = Join-Path $RepoRoot "templates\env.example"
$envDest = Join-Path $zoteroData ".env"
if (-not (Test-Path $envDest)) {
  Copy-Item $envExample $envDest
  Write-Host "created $envDest  (키를 여기에 넣거나 Windows 사용자 환경변수로 등록)"
}
Copy-Item -Force (Join-Path $PSScriptRoot "start-zotero.ps1") (Join-Path $zoteroData "start-zotero.ps1")
Copy-Item -Force (Join-Path $PSScriptRoot "start-zotero.bat") (Join-Path $zoteroData "start-zotero.bat")

# --- user env paths (not API keys) ---
Write-Step "경로 환경변수"
[Environment]::SetEnvironmentVariable("PAPER_CURATION_DIR", $PaperCurationDir, "User")
[Environment]::SetEnvironmentVariable("PAPER_CURATION_ROOT", $PaperCurationDir, "User")
[Environment]::SetEnvironmentVariable("ZOTERO_DIR", (Join-Path $env:USERPROFILE "Zotero"), "User")

Write-Host "`n설치 스크립트 완료." -ForegroundColor Green
Write-Host "다음:"
Write-Host "  1) Windows 사용자 환경변수에 ANTHROPIC_API_KEY / GOOGLE_API_KEY / OPENAI_API_KEY / ZOTERO_API_KEY 등록"
Write-Host "     또는 $envDest 에 키를 넣고 start-zotero.bat 으로 Zotero 실행"
Write-Host "  2) Zotero 실행 → 도구 → 플러그인 에서 Paper Curio 확인"
Write-Host "  3) 컬렉션 우클릭 → 이 컬렉션 전체 처리"
