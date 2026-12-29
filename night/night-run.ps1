<#
  야간 무인 작업 실행기 — night-run.ps1
  실행(프로젝트 루트에서):
    powershell -NoProfile -ExecutionPolicy Bypass -File night\night-run.ps1
  리허설(S0 한 번만, 약 10~20분):
    powershell -NoProfile -ExecutionPolicy Bypass -File night\night-run.ps1 -MaxRuns 1

  자기 전 체크: 전원 연결 · 노트북 덮개 열어 두기 · Windows 업데이트 일시 중지 · 쿨링팬
              rojo serve 별도 창 · Studio(야간 근무) 하나 + Rojo 플러그인 연결 · Unity 열림(모달 없음)
  잠자기 방지는 스크립트가 실행되는 동안만 켠다(끝나면 자동으로 원래대로 돌아감). Studio 화면을 찍어야 해서 모니터도 켜 둔다.
              Studio 창은 최소화하지 말 것(최소화되면 30초 안에 자동으로 복원한다. 다른 일을 할 때는 다른 창 뒤에 둔다). Win+L로 잠그지 말 것.
  중단: 이 창에서 Ctrl+C(보고서는 그래도 작성된다).
#>
param(
  [double]$Hours = 8,
  [int]$MaxRuns = 999,
  [int]$RunTimeoutMin = 75,
  [int]$LimitWaitMin = 30,
  [string]$Model = "claude-opus-5-6",
  [string]$EscalateModel = "claude-opus-5-6",
  [int]$MaxTurns = 90
)

$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Root    = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$Night   = Join-Path $Root "night"
$LogDir  = Join-Path $Night "logs"
New-Item -ItemType Directory -Force $LogDir | Out-Null
$State   = Join-Path $Night "NIGHT_STATE.md"
$Utf8    = New-Object System.Text.UTF8Encoding($false)
$Date    = Get-Date -Format "yyyy-MM-dd"
$Branch  = "night/$Date"
$MainLog = Join-Path $LogDir "run_$Date.log"
$Start   = Get-Date
$Deadline = $Start.AddHours($Hours)

$script:runs = 0; $script:limitWaits = 0; $script:timeouts = 0
$attempts = @{}
$findMoreDone = $false

function Log([string]$m) {
  $line = "[{0}] {1}" -f (Get-Date -Format "MM-dd HH:mm:ss"), $m
  Write-Host $line
  [IO.File]::AppendAllText($MainLog, $line + "`r`n", $Utf8)
}
function ReadText([string]$p) { if (Test-Path $p) { return [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) } else { return "" } }
function WriteText([string]$p, [string]$t) { [IO.File]::WriteAllText($p, $t, $Utf8) }

# ---- 잠자기 방지(이 프로세스가 살아 있는 동안만) ----
Add-Type -Namespace NightRun -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
[NightRun.Power]::SetThreadExecutionState([uint32]2147483651) | Out-Null   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED

# ---- Studio 창 복원(최소화되면 3D를 그리지 않아 스크린샷이 빈 화면이 된다) ----
Add-Type -Namespace NightRun -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);'
function Restore-Studio {
  foreach ($p in @(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue)) {
    if ($p.MainWindowHandle -ne 0 -and [NightRun.Win]::IsIconic($p.MainWindowHandle)) {
      [NightRun.Win]::ShowWindow($p.MainWindowHandle, 4) | Out-Null   # SW_SHOWNOACTIVATE: 포커스는 뺏지 않음
      Log "Studio 창이 최소화돼 있어 복원함"; Start-Sleep -Seconds 3
    }
  }
}

# ---- 스크린샷 옮기기: night/shots/COPY.txt의 「이름|원본 경로」 줄을 읽는다(원본은 Claude 도구 결과 폴더의 그림만) ----
function Save-Shots {
  $dir = Join-Path $Night "shots"; $list = Join-Path $dir "COPY.txt"
  if (-not (Test-Path $list)) { return }
  $base = [IO.Path]::GetFullPath((Join-Path $env:USERPROFILE ".claude\projects")) + "\"
  $n = 0
  foreach ($line in ((ReadText $list) -split "`r?`n")) {
    $f = $line.Split("|", 2); if ($f.Count -ne 2) { continue }
    $name = $f[0].Trim()
    try { $src = [IO.Path]::GetFullPath($f[1].Trim()) } catch { continue }
    if ($name -notmatch '^[\w-]+\.(jpg|jpeg|png)$' -or $src -notmatch '\\tool-results\\[^\\]+\.(jpg|jpeg|png)$' -or
        -not $src.StartsWith($base, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $src)) { Log "스크린샷 건너뜀: $line"; continue }
    Copy-Item -LiteralPath $src -Destination (Join-Path $dir $name) -Force; $n++
  }
  Remove-Item -LiteralPath $list -Force
  Log "스크린샷 $n 장 저장(night/shots)"
}

# ---- 단계 표 읽기 ----
function Get-StepMatches { [regex]::Matches((ReadText $State), '(?m)^- \[( |x|!)\] (\S+)') }
function Get-NextStep { foreach ($m in Get-StepMatches) { if ($m.Groups[1].Value -eq ' ') { return $m.Groups[2].Value } }; return $null }
function Get-Mark([string]$id) { foreach ($m in Get-StepMatches) { if ($m.Groups[2].Value -eq $id) { return $m.Groups[1].Value } }; return $null }
function Set-Blocked([string]$id, [string]$why) {
  $t = ReadText $State
  $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
  $lines = $t -split "`r?`n"
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i].StartsWith("- [ ] $id ")) { $lines[$i] = "- [!]" + $lines[$i].Substring(5) + " — 막힘(스크립트): $why"; break }
  }
  WriteText $State ($lines -join $nl)
}

function Test-Rojo { [bool](Get-NetTCPConnection -LocalPort 34872 -State Listen -ErrorAction SilentlyContinue) }

# ---- git (Claude 대신 스크립트가 실행) ----
function Commit-All([string]$msg) {
  & git add -A -- src docs night .gitignore 2>&1 | Out-Null
  $staged = & git diff --cached --name-only
  if (-not $staged) { Log "커밋할 변경 없음"; return $null }
  $mf = Join-Path $LogDir "commitmsg.tmp"; WriteText $mf $msg
  & git commit -q -F $mf 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { Log "git commit 실패"; return $null }
  $h = (& git rev-parse --short HEAD); Log "커밋 $h : $(($msg -split "`n")[0])"; return $h
}
function Stash-Src([string]$id) {
  $dirty = & git status --porcelain -- src
  if ($dirty) {
    & git stash push -u -m "night-$id 실패 작업" -- src 2>&1 | Out-Null
    if (Test-Rojo) { Log "src 변경을 stash로 보관: night-$id (Rojo가 Studio 스크립트도 되돌림)" }
    else { Log "src 변경을 stash로 보관: night-$id — Rojo OFF라 Studio에는 stash된 코드가 남아 있을 수 있음" }
  }
}

# ---- 프롬프트 ----
function Build-Prompt([string]$id, [int]$att) {
  $base = ReadText (Join-Path $Night "STEP_PROMPT.md")
  $gs = (& git status --short -- src docs) -join "`n"; if (-not $gs) { $gs = "(깨끗함)" }
  $rojo = if (Test-Rojo) { "ON" } else { "OFF" }
  return $base + "`n`n## 실행 정보 (스크립트가 채움)`n" +
    "- 이번 단계: $id  (시도 $($att + 1)/3)`n" +
    "- 시각: $(Get-Date -Format 'yyyy-MM-dd HH:mm') · 종료 예정: $($Deadline.ToString('MM-dd HH:mm'))`n" +
    "- Rojo serve 포트 34872: $rojo`n" +
    "- git status (src·docs):`n$gs`n"
}

# ---- claude 한 번 실행(시간 제한 포함) ----
function Invoke-Claude([string]$prompt, [string]$model, [string]$tag) {
  $stamp = Get-Date -Format "MMdd-HHmmss"
  $pf = Join-Path $LogDir "$stamp-$tag.prompt.md"; WriteText $pf $prompt
  $of = Join-Path $LogDir "$stamp-$tag.out.json"
  $ef = Join-Path $LogDir "$stamp-$tag.err.log"
  $settings = Join-Path $Night "night-settings.json"
  $mcp = Join-Path $Night "mcp.json"
  $argLine = "/c claude -p --output-format json --permission-mode acceptEdits --max-turns $MaxTurns --model $model --settings `"$settings`" --mcp-config `"$mcp`" --strict-mcp-config"
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process -FilePath "cmd.exe" -ArgumentList $argLine -WorkingDirectory $Root -NoNewWindow -PassThru `
       -RedirectStandardInput $pf -RedirectStandardOutput $of -RedirectStandardError $ef
  $timedOut = $false
  while (-not $p.WaitForExit(30000)) {
    if ($sw.Elapsed.TotalMinutes -ge $RunTimeoutMin) { $timedOut = $true; & taskkill /T /F /PID $p.Id 2>&1 | Out-Null; break }
    Restore-Studio   # 단계 도중에 최소화돼도 사진이 찍히게
  }
  $sw.Stop(); $script:runs++
  $json = $null; try { $json = (ReadText $of) | ConvertFrom-Json } catch { }
  $summary = ""
  if ($json) {
    $res = ([string]$json.result) -replace "\s+", " "
    if ($res.Length -gt 160) { $res = $res.Substring(0, 160) }
    $summary = "턴 {0}, 결과: {1}" -f $json.num_turns, $res
  }
  Log ("  끝남 {0:N1}분 {1} {2}" -f $sw.Elapsed.TotalMinutes, $(if ($timedOut) { "(시간 초과→강제 종료)" } else { "" }), $summary)
  return [pscustomobject]@{ TimedOut = $timedOut; Minutes = $sw.Elapsed.TotalMinutes; Text = ((ReadText $of) + " " + (ReadText $ef)) }
}
function Test-LimitHit($r) { return ($r.Text -match '(?i)usage limit|rate limit|limit reached|limit will reset|resets at|hit your limit|429|overloaded') }

function Wait-Memory {
  for ($i = 0; $i -lt 6; $i++) {
    $freeGB = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB
    if ($freeGB -ge 1.0) { return }
    Log ("여유 메모리 {0:N1}GB → 5분 대기" -f $freeGB); Start-Sleep -Seconds 300
  }
}

function Write-Report {
  $rp = Join-Path $Night "REPORT_$Date.md"
  $commits = (& git log --oneline "$BaseCommit..HEAD") -join "`n"
  $stashes = (& git stash list | Select-String "night-") -join "`n"; if (-not $stashes) { $stashes = "(없음)" }
  # 스크린샷(구현 확인용): night/shots/*.jpg|png → 보고서에 이미지로 붙임
  $shotDir = Join-Path $Night "shots"
  $shots = "(없음)"
  if (Test-Path $shotDir) {
    $files = Get-ChildItem $shotDir -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } | Sort-Object Name
    if ($files) { $shots = ($files | ForEach-Object { "### $($_.BaseName)`n![$($_.BaseName)](shots/$($_.Name))`n" }) -join "`n" }
  }
  $txt = "# 야간 작업 보고서 ($Date)`n`n" +
    "- 실행: $($Start.ToString('HH:mm')) ~ $(Get-Date -Format 'HH:mm') · claude 실행 $($script:runs)회 · 한도 대기 $($script:limitWaits)회 · 시간 초과 $($script:timeouts)회`n" +
    "- 브랜치: $Branch (시작 커밋 $BaseCommit, 원래 브랜치 $OrigBranch)`n`n" +
    "## 커밋`n$commits`n`n## 보관한 실패 작업 (git stash)`n$stashes`n`n" +
    "## 핵심 구현 스크린샷 (설명은 아래 「스크린샷」 절)`n$shots`n`n" +
    "## 아침에 확인할 것`n" +
    "1. 아래 단계 표의 [!] 항목, 「결정 기록」, 「인스턴스 변경」`n" +
    "2. 변경 검토: git log --stat $BaseCommit..HEAD`n" +
    $(if ($OrigBranch -ne $Branch) { "3. 괜찮으면: git switch $OrigBranch ; git merge $Branch`n" } else { "3. 괜찮으면: 이미 $Branch 에서 시작했으므로 합칠 대상 브랜치(예: main)로 옮긴 뒤 git merge $Branch`n" }) +
    "4. 플레이스를 되돌려야 하면 Studio 버전 기록에서 시작 전 버전(아래 「기준선」의 마지막 저장 버전)으로 복원`n" +
    "5. 실행별 로그: night/logs/`n`n---`n`n" + (ReadText $State)
  WriteText $rp $txt
  Commit-All "[야간] 아침 보고서" | Out-Null
  Log "보고서: $rp"
}

# ================= 시작 =================
Log "야간 작업 시작 (최대 $Hours 시간, 모델 $Model → 막히면 $EscalateModel)"
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Log "claude 명령을 찾을 수 없음 → 중단"; exit 1 }
if (& git status --porcelain -- src docs) { Log "src/docs에 커밋 안 된 변경이 있음 → 직접 커밋하거나 정리한 뒤 다시 실행"; exit 1 }
$OrigBranch = (& git rev-parse --abbrev-ref HEAD)
if ($OrigBranch -ne $Branch) {
  & git switch -c $Branch 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { & git switch $Branch 2>&1 | Out-Null }
}
$BaseCommit = (& git rev-parse --short HEAD)
Commit-All "[야간] 작업 준비 (night 폴더)" | Out-Null
if (-not (Test-Rojo)) { Log "경고: rojo serve가 꺼져 있음 — 켜질 때까지 단계를 돌리지 않고 대기함" }

try {
  while ((Get-Date) -lt $Deadline -and $script:runs -lt $MaxRuns) {
    Wait-Memory
    $step = Get-NextStep

    if (-not $step) {
      if ($findMoreDone) { Log "남은 할 일 없음 → 종료"; break }
      $findMoreDone = $true
      Log "본 단계·추가 작업 완료 → 추가 작업 찾기"
      $r = Invoke-Claude (Build-Prompt "FIND_MORE" 0) $Model "FIND_MORE"
      Commit-All "[야간] 추가 작업 목록 보충" | Out-Null
      continue
    }

    # Rojo가 꺼지면 Studio 스크립트가 src와 어긋날 수 있다 → 단계를 돌리지 않고 기다린다(시도 횟수 안 씀)
    if (-not (Test-Rojo)) {
      Log "Rojo serve 꺼짐(포트 34872) → $LimitWaitMin 분 대기 후 다시 확인"
      Start-Sleep -Seconds ($LimitWaitMin * 60)
      continue
    }

    if (-not $attempts.ContainsKey($step)) { $attempts[$step] = 0 }
    $model = if ($attempts[$step] -ge 2) { $EscalateModel } else { $Model }
    Log "실행 $($script:runs + 1): $step (시도 $($attempts[$step] + 1)/3, $model)"
    Restore-Studio
    $r = Invoke-Claude (Build-Prompt $step $attempts[$step]) $model $step
    Save-Shots
    if ($r.TimedOut) { $script:timeouts++ }
    if ($r.Text -match '(?i)Failed to authenticate|OAuth session expired|Please run /login|Invalid API key') {
      Log "로그인 만료로 진행 불가 → 중단(아침에 터미널에서 claude 실행 후 /login)"; break
    }

    $mark = Get-Mark $step
    if ($mark -eq 'x') {
      $cm = Join-Path $Night "COMMIT_MSG.txt"
      $msg = if (Test-Path $cm) { ReadText $cm } else { "[야간 $step] 완료" }
      if (Test-Path $cm) { Remove-Item $cm -Force }
      Commit-All $msg | Out-Null
      continue
    }
    if ($mark -eq '!') {
      Stash-Src $step
      Commit-All "[야간 $step] 막힘 기록" | Out-Null
      continue
    }

    # 진행 없음: 한도/일시 오류인지, 실제 실패인지 구분
    if (-not $r.TimedOut -and ((Test-LimitHit $r) -or $r.Minutes -lt 3)) {
      $script:limitWaits++
      Log "진행 없음(한도 또는 일시 오류로 판단) → $LimitWaitMin 분 대기"
      Start-Sleep -Seconds ($LimitWaitMin * 60)
      continue
    }
    $attempts[$step]++
    if ($attempts[$step] -ge 3) {
      Stash-Src $step
      Set-Blocked $step "3회 실행에도 완료 못 함(night/logs 참고)"
      Commit-All "[야간 $step] 3회 실패로 건너뜀" | Out-Null
    }
  }
}
finally {
  Write-Report
  [NightRun.Power]::SetThreadExecutionState([uint32]2147483648) | Out-Null   # 잠자기 방지 해제
  Log "끝"
}
