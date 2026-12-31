<#
  야간 무인 작업 실행기 — night-run.ps1
  실행(프로젝트 루트에서):
    powershell -NoProfile -ExecutionPolicy Bypass -File night\night-run.ps1
    연속 모드(기본): 아래 중단 조건까지 계속 돈다.
      … -File night\night-run.ps1 -Mode Continuous
    단일 단계 모드: 단계 하나만 끝내고([x]·[!]·3회 실패) 보고서를 쓴 뒤 멈춘다. 큐가 비었으면 한 단계만 세워서 한다.
      … -File night\night-run.ps1 -Mode Single
      … -File night\night-run.ps1 -Mode Single -StepId <단계ID>     (NIGHT_STATE.md의 [ ] 단계를 골라서)

  자기 전 체크: 전원 연결 · 노트북 덮개 열어 두기 · Windows 업데이트 일시 중지 · 쿨링팬
              rojo serve 별도 창 · Studio(야간 근무) 하나 + Rojo 플러그인 연결 · Unity 열림(모달 없음)
  잠자기 방지는 스크립트가 실행되는 동안만 켠다(끝나면 자동으로 원래대로 돌아감). Studio 화면을 찍어야 해서 모니터도 켜 둔다.
              Studio 창은 최소화하지 말 것(최소화되면 30초 안에 자동으로 복원한다. 다른 일을 할 때는 다른 창 뒤에 둔다). Win+L로 잠그지 말 것.

  연속 모드 흐름: 큐가 비면 PLAN(단계 수립) → 단계 실행 → 다시 PLAN … 을 아래 중단 조건까지 반복한다.
  중단: 프로젝트 루트에 OVERNIGHT_STOP 파일을 만들면 하던 단계만 끝내고 멈춘다. 다시 실행하기 전에 그 파일을 지운다.
            New-Item OVERNIGHT_STOP
        바로 멈추려면 이 창에서 Ctrl+C(보고서는 그래도 작성된다).
  사용량 한도: 끝내지 않는다. 리셋 시각까지 기다렸다가 하던 단계를 이어서 한다(실패 횟수에 세지 않음).
  스스로 멈추는 경우: 로그인 만료 · 크레딧 부족 · Studio/MCP/Rojo 끊김 · 같은 단계 3회 실패 · 단계 수립 연속 실패 ·
                      git 오류 · 유니티 저장소 변경 감지 · 유효한 변경 없는 주기 연속(-MaxIdleCycles)
#>
param(
  [ValidateSet("Continuous", "Single")][string]$Mode = "Continuous",
  [string]$StepId = "",        # Single에서만: 실행할 단계 ID(비우면 큐의 첫 단계)
  [double]$Hours = 0,          # 0 = 시간 제한 없음
  [int]$MaxRuns = 0,           # 0 = 횟수 제한 없음
  [int]$RunTimeoutMin = 75,
  [int]$RetryWaitSec = 120,    # 연결·일시 오류를 다시 확인하는 간격
  [int]$LimitWaitMin = 30,     # 한도 안내에 리셋 시각이 없을 때 다시 해 보는 간격
  [int]$LimitMarginSec = 90,   # 리셋 시각 뒤에 더 기다리는 여유
  [int]$PlanMax = 4,           # 한 주기에 새로 세우는 단계 수
  [int]$MaxIdleCycles = 2,     # 유효한 변경 없는 주기가 이만큼 이어지면 종료
  [string]$UnityRoot = "G:\NCAI_BrokenCompass",
  [string]$StudioProcess = "RobloxStudioBeta",
  [int]$RojoPort = 34872,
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
# 같은 날 다시 돌리면 _2, _3을 붙인다(지난 브랜치·보고서에 섞이지 않게)
$RunId = $Date
for ($n = 2; $true; $n++) {
  & git rev-parse --verify --quiet "refs/heads/night/$RunId" 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0 -and -not (Test-Path (Join-Path $Night "REPORT_$RunId.md"))) { break }
  $RunId = "${Date}_$n"
}
$Branch  = "night/$RunId"
$MainLog = Join-Path $LogDir "run_$RunId.log"
$Start   = Get-Date
$Deadline = if ($Hours -gt 0) { $Start.AddHours($Hours) } else { [DateTime]::MaxValue }
$Single  = $Mode -eq "Single"
if ($Single) { $PlanMax = 1 }
$StopFile = Join-Path $Root "OVERNIGHT_STOP"
$DiscFile = Join-Path $Night "DISCONNECTED.txt"   # 단계가 Studio·MCP에 닿지 못하면 사유를 적는다

$script:runs = 0; $script:retries = 0; $script:timeouts = 0; $script:limitWaits = 0
$script:stop = $null      # 중단 사유(값이 들어가면 루프가 끝난다)
$script:current = $null   # 아직 [x]·[!]로 끝나지 않은 단계
$script:child = $null
$script:transient = 0; $script:disc = 0
$planRetry = $false; $cycle = 0; $cycleValid = 0; $idle = 0; $script:planFails = 0; $totalValid = 0
$attempts = @{}

function Log([string]$m) {
  $line = "[{0}] {1}" -f (Get-Date -Format "MM-dd HH:mm:ss"), $m
  Write-Host $line
  [IO.File]::AppendAllText($MainLog, $line + "`r`n", $Utf8)
}
function ReadText([string]$p) { if (Test-Path $p) { return [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) } else { return "" } }
function WriteText([string]$p, [string]$t) { [IO.File]::WriteAllText($p, $t, $Utf8) }
function Stop-Night([string]$why) { if (-not $script:stop) { $script:stop = $why; Log "중단: $why" } }
function Wait-Sec([int]$sec) {   # 기다리는 동안에도 중단 파일을 본다
  $until = (Get-Date).AddSeconds($sec)
  while ((Get-Date) -lt $until -and -not (Test-Path $StopFile)) { Start-Sleep -Seconds ([Math]::Min(5, [Math]::Max(1, $sec))) }
}

# ---- 잠자기 방지(이 프로세스가 살아 있는 동안만) ----
Add-Type -Namespace NightRun -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
[NightRun.Power]::SetThreadExecutionState([uint32]2147483651) | Out-Null   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED

# ---- Studio 창 복원(최소화되면 3D를 그리지 않아 스크린샷이 빈 화면이 된다) ----
Add-Type -Namespace NightRun -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);'
function Restore-Studio {
  foreach ($p in @(Get-Process $StudioProcess -ErrorAction SilentlyContinue)) {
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

function Test-Rojo { [bool](Get-NetTCPConnection -LocalPort $RojoPort -State Listen -ErrorAction SilentlyContinue) }
# Studio 프로세스와 Rojo를 확인한다. 끊겼으면 RetryWaitSec 간격으로 두 번 더 보고, 그래도 없으면 사유를 돌려준다.
function Get-ConnProblem {
  for ($i = 1; $true; $i++) {
    $bad = @()
    if (-not (Get-Process $StudioProcess -ErrorAction SilentlyContinue)) { $bad += "Studio가 꺼져 있음" }
    if (-not (Test-Rojo)) { $bad += "Rojo serve 꺼짐(포트 $RojoPort)" }
    if (-not $bad) { return $null }
    if ($i -ge 3 -or (Test-Path $StopFile)) { return ($bad -join ", ") }
    Log "$($bad -join ', ') → $RetryWaitSec 초 뒤 다시 확인($i/3)"; Wait-Sec $RetryWaitSec
  }
}

# ---- 유니티 저장소 지문(읽기만): 바뀐 파일 목록 + 크기·수정 시각. 덤프 출력 폴더(Builds/RobloxTest)는 뺀다 ----
function Get-UnityPrint {
  $out = & git --no-optional-locks -c core.quotepath=false -C $UnityRoot status --porcelain 2>$null
  if ($LASTEXITCODE -ne 0) { return $null }
  $rows = foreach ($l in @($out)) {
    if (-not $l -or $l -match 'Builds/RobloxTest') { continue }
    $f = Get-Item -LiteralPath (Join-Path $UnityRoot $l.Substring(3).Trim('"')) -ErrorAction SilentlyContinue
    if ($f -and -not $f.PSIsContainer) { "$l|$($f.Length)|$($f.LastWriteTimeUtc.Ticks)" } else { $l }
  }
  return "U:" + ($rows -join "`n")
}

# ---- 유효한 변경 판정 ----
function Get-Section([string]$title) {
  $m = [regex]::Match((ReadText $State), "(?ms)^## $([regex]::Escape($title))[^\n]*\n(.*?)(?=^## |\z)")
  if ($m.Success) { return $m.Groups[1].Value.Trim() } else { return "" }
}
# 방금 커밋에서 테스트 밖 src의 실제 코드 줄이 바뀌었는가(빈 줄·주석 줄은 세지 않는다)
function Test-SrcChanged {
  $d = & git diff -U0 -w HEAD~1 HEAD -- src ":(exclude)src/tests"
  return [bool](@($d) | Where-Object { $_ -match '^[+-](?![+-])' -and $_ -notmatch '^[+-]\s*(--|$)' } | Select-Object -First 1)
}

# ---- git (Claude 대신 스크립트가 실행) ----
function Commit-All([string]$msg, [string[]]$paths = @("src", "docs", "night", ".gitignore")) {
  & git add -A -- $paths 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { Stop-Night "git add 실패"; return $null }
  $staged = & git diff --cached --name-only
  if (-not $staged) { Log "커밋할 변경 없음"; return $null }
  $mf = Join-Path $LogDir "commitmsg.tmp"; WriteText $mf $msg
  & git commit -q -F $mf 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { Stop-Night "git commit 실패"; return $null }
  $h = (& git rev-parse --short HEAD); Log "커밋 $h : $(($msg -split "`n")[0])"; return $h
}
function Stash-Src([string]$id, [string[]]$paths = @("src")) {
  $dirty = & git status --porcelain -- $paths
  if ($dirty) {
    & git stash push -u -m "night-$id 실패 작업" -- $paths 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0 -or (& git status --porcelain -- $paths)) { Stop-Night "git stash 실패(되돌리지 못한 변경이 $($paths -join ', ')에 남아 있음)"; return }
    if (Test-Rojo) { Log "$($paths -join '·') 변경을 stash로 보관: night-$id (Rojo가 Studio 스크립트도 되돌림)" }
    else { Log "src 변경을 stash로 보관: night-$id — Rojo OFF라 Studio에는 stash된 코드가 남아 있을 수 있음" }
  }
}

# ---- 프롬프트 ----
function Build-Prompt([string]$id, [int]$att, [string]$extra = "") {
  $base = ReadText (Join-Path $Night "STEP_PROMPT.md")
  $gs = (& git status --short -- src docs) -join "`n"; if (-not $gs) { $gs = "(깨끗함)" }
  $rojo = if (Test-Rojo) { "ON" } else { "OFF" }
  return $base + "`n`n## 실행 정보 (스크립트가 채움)`n" +
    "- 이번 단계: $id  (시도 $($att + 1)/3)`n" +
    "- 시각: $(Get-Date -Format 'yyyy-MM-dd HH:mm') · 주기 $cycle`n" +
    "- Rojo serve 포트 ${RojoPort}: $rojo`n" + $extra +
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
  $script:child = $p
  $timedOut = $false
  while (-not $p.WaitForExit(30000)) {
    if ($sw.Elapsed.TotalMinutes -ge $RunTimeoutMin) { $timedOut = $true; & taskkill /T /F /PID $p.Id 2>&1 | Out-Null; break }
    Restore-Studio   # 단계 도중에 최소화돼도 사진이 찍히게
  }
  $sw.Stop(); $script:runs++; $script:child = $null
  $json = $null; try { $json = (ReadText $of) | ConvertFrom-Json } catch { }
  $summary = ""
  if ($json) {
    $res = ([string]$json.result) -replace "\s+", " "
    if ($res.Length -gt 160) { $res = $res.Substring(0, 160) }
    $summary = "턴 {0}, 결과: {1}" -f $json.num_turns, $res
  }
  Log ("  끝남 {0:N1}분 {1} {2}" -f $sw.Elapsed.TotalMinutes, $(if ($timedOut) { "(시간 초과→강제 종료)" } else { "" }), $summary)
  # 오류로 끝났을 때만 오류 글을 본다(정상 출력의 숫자·문장을 한도로 오인하지 않게)
  $err = ""
  if (-not $timedOut) {
    if (-not $json) { $err = (ReadText $of) + " " + (ReadText $ef); if (-not $err.Trim()) { $err = "출력 없음" } }
    elseif ($json.is_error) { $err = "{0} {1} {2} {3}" -f $json.subtype, $json.result, ($json.errors -join " "), (ReadText $ef) }
  }
  return [pscustomobject]@{ TimedOut = $timedOut; Minutes = $sw.Elapsed.TotalMinutes; Err = $err }
}
# 오류 종류: auth(로그인) · credit(크레딧 부족, 기다려도 안 풀림) · limit(사용량 한도) · transient(서버 과부하·네트워크, 너무 빨리 끝남) · 빈 값(보통 실패)
function Get-ErrKind($r) {
  if ($r.Err -match '(?i)Failed to authenticate|OAuth (session|token)[^.]*expired|Please run /login|Invalid API key') { return "auth" }
  if ($r.Err -match '(?i)credit balance') { return "credit" }
  if ($r.Err -match '(?i)usage limit|hit your [\w -]*limit|limit reached|limit will reset|out of [\w ]*usage') { return "limit" }
  if ($r.TimedOut -or $r.Err -match 'error_max_turns') { return "" }
  if ($r.Err -match '(?i)rate.?limit|overloaded|API Error|ECONN|ETIMEDOUT|fetch failed' -or $r.Minutes -lt 3) { return "transient" }
  return ""
}
# 한도 안내의 리셋 시각(「resets 5:50am」, 「resets Jan 3, 5am」)을 이 PC 시각으로 읽는다. 못 읽으면 $null
function Get-ResetTime([string]$text, [DateTime]$now = (Get-Date)) {
  $m = [regex]::Match($text, '(?i)resets?\s+(?:at\s+)?(?:([a-z]{3})[a-z]*\s+(\d{1,2})(?:,|\s+at)?\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)')
  if (-not $m.Success) { return $null }
  $h = ([int]$m.Groups[3].Value) % 12; if ($m.Groups[5].Value -eq "pm") { $h += 12 }
  $min = if ($m.Groups[4].Success) { [int]$m.Groups[4].Value } else { 0 }
  try {
    if ($m.Groups[1].Success) {
      $mon = [array]::IndexOf(@("jan","feb","mar","apr","may","jun","jul","aug","sep","oct","nov","dec"), $m.Groups[1].Value.ToLower()) + 1
      $t = New-Object DateTime($now.Year, $mon, [int]$m.Groups[2].Value, $h, $min, 0)
      if ($t -lt $now.AddDays(-30)) { $t = $t.AddYears(1) }
    }
    else {
      $t = $now.Date.AddHours($h).AddMinutes($min)
      if ($t -lt $now.AddHours(-1)) { $t = $t.AddDays(1) }   # 한 시간 안쪽으로 지난 시각은 방금 풀린 것으로 본다
    }
  } catch { return $null }
  return $t
}
# 사용량 한도: 리셋까지 기다린다. 하던 단계의 변경은 그대로 두고, 풀리면 같은 단계를 이어서 한다.
function Wait-Limit($r) {
  # 기다리는 동안 사람이 유니티를 고칠 수 있으니, 단계가 만든 변경은 지금 검사하고 기준은 기다린 뒤 다시 잡는다
  if ((Get-UnityPrint) -ne $script:unityPrint) { Stop-Night "유니티 저장소에 변경이 생김(직접 고친 것이 아니면 확인할 것)"; return }
  $script:limitWaits++
  $now = Get-Date; $reset = Get-ResetTime $r.Err $now
  if (-not $reset) { $until = $now.AddMinutes($LimitWaitMin); $why = "리셋 시각을 읽지 못해 $LimitWaitMin 분 뒤 다시 시도" }
  elseif ($reset -le $now) { $until = $now.AddMinutes(5); $why = "리셋 시각이 막 지남" }
  else { $until = $reset.AddSeconds($LimitMarginSec); $why = "리셋 $($reset.ToString('MM-dd HH:mm'))" }
  if ($until -gt $Deadline) { $until = $Deadline }
  Log "사용량 한도 도달($why) → $($until.ToString('MM-dd HH:mm:ss'))까지 대기"
  Wait-Sec ([int][Math]::Max(1, ($until - (Get-Date)).TotalSeconds))
  if (Test-Path $StopFile) { return }
  $u = Get-UnityPrint
  if ($null -eq $u) { Stop-Night "유니티 저장소 상태를 읽을 수 없음($UnityRoot)"; return }
  $script:unityPrint = $u
  Log "한도 대기 끝 → 이어서 진행"
}
# 진행이 없는 실행의 오류를 처리한다. $true면 이번 실행은 실패 횟수에 세지 않는다.
function Test-NoFault($r, [string]$what) {
  if (Test-Path $DiscFile) {
    $why = (ReadText $DiscFile).Trim(); Remove-Item -LiteralPath $DiscFile -Force
    $script:disc++
    if ($script:disc -ge 2) { Stop-Night "Studio·MCP 연결 불가($what): $why" }
    else { Log "Studio·MCP 연결 불가: $why → $RetryWaitSec 초 뒤 다시"; Wait-Sec $RetryWaitSec }
    return $true
  }
  switch (Get-ErrKind $r) {
    "auth"  { Stop-Night "로그인 만료(터미널에서 claude 실행 후 /login)"; return $true }
    "credit" { Stop-Night "크레딧 부족(기다려도 풀리지 않음)"; return $true }
    "limit" { Wait-Limit $r; return $true }
    "transient" {
      $script:transient++; $script:retries++
      if ($script:transient -ge 3) { Stop-Night "일시 오류가 3번 이어짐($what, night/logs 참고)" }
      else { Log "진행 없음(일시 오류로 판단) → $RetryWaitSec 초 뒤 다시"; Wait-Sec $RetryWaitSec }
      return $true
    }
  }
  return $false
}

# ---- 단계 수립(PLAN): NIGHT_STATE.md에만 새 단계를 적게 하고, 결과를 검사한다 ----
function Invoke-Plan {
  $before = ReadText $State
  $prefix = "A" + (Get-Date $Start -Format "MMdd") + $RunId.Substring(10) + "c$cycle-"
  $oldIds = @(Get-StepMatches | ForEach-Object { $_.Groups[2].Value })
  $heads = @([regex]::Matches($before, '(?m)^## [^\r\n(]+') | ForEach-Object { $_.Value.Trim() })
  $extra = "- 새 단계 ID 앞부분: $prefix (예: ${prefix}1) · 최대 $PlanMax 줄`n" +
           "- 유효한 변경 없는 주기: 연속 $idle/$MaxIdleCycles (이만큼 이어지면 실행기가 끝난다)`n"
  if ($before.Length -gt 40000) {
    $arc = Join-Path $Night "archive"; New-Item -ItemType Directory -Force $arc | Out-Null
    $name = "NIGHT_STATE_${RunId}_c$cycle.md"; WriteText (Join-Path $arc $name) $before
    $extra += "- 상태 파일이 길다. 전체를 night/archive/$name 에 보관했으니 STEP_PROMPT의 「정리」대로 줄인다`n"
  }
  $r = Invoke-Claude (Build-Prompt "PLAN" 0 $extra) $Model "PLAN"
  if ($r.TimedOut) { $script:timeouts++ }
  Stash-Src "PLAN" @("src", "docs")
  if ($script:stop) { return $false }

  $new = @(Get-StepMatches); $ids = @($new | ForEach-Object { $_.Groups[2].Value })
  $open = @($new | Where-Object { $_.Groups[1].Value -eq ' ' } | ForEach-Object { $_.Groups[2].Value })
  $now = ReadText $State; $bad = $null
  if ($ids.Count -ne @($ids | Select-Object -Unique).Count) { $bad = "단계 ID 중복" }
  foreach ($id in $open) {
    if ($id -notmatch ('^' + [regex]::Escape($prefix) + '[1-9]\d*$')) { $bad = "ID 형식이 다름: $id" }
    if ($oldIds -contains $id) { $bad = "이미 쓴 ID: $id" }
  }
  foreach ($h in $heads) { if (-not $now.Contains($h)) { $bad = "절이 사라짐: $h" } }
  if ($open.Count -gt $PlanMax) { $bad = "단계가 $PlanMax 개를 넘음($($open.Count))" }
  if ($bad) { WriteText $State $before; Log "단계 수립 결과를 버림: $bad" }
  elseif ($now -ne $before -and -not $r.Err -and -not $r.TimedOut) {
    $script:transient = 0; $script:disc = 0
    if (Test-Path $DiscFile) { Remove-Item -LiteralPath $DiscFile -Force }
    Log "단계 $($open.Count)개 수립: $($open -join ', ')"
    Commit-All "[야간] 단계 수립 (주기 $cycle)" | Out-Null
    return $true
  }
  else { WriteText $State $before }
  # 수립 결과가 잘못된 것은 연결·일시 오류가 아니다
  if ((-not $bad -or $r.Err) -and (Test-NoFault $r "PLAN")) { return $false }
  $script:planFails++
  if ($script:planFails -ge 3) { Stop-Night "단계 수립이 3번 이어서 실패" }
  return $false
}

function Wait-Memory {
  for ($i = 0; $i -lt 6; $i++) {
    $freeGB = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB
    if ($freeGB -ge 1.0) { return }
    Log ("여유 메모리 {0:N1}GB → 5분 대기" -f $freeGB); Wait-Sec 300
  }
}

function Write-Report {
  $rp = Join-Path $Night "REPORT_$RunId.md"
  $hold = Get-Section "보류 목록"; if (-not $hold) { $hold = "(없음)" }
  $commits = (& git log --oneline "$BaseCommit..HEAD") -join "`n"
  $stashes = (& git stash list | Select-String "night-") -join "`n"; if (-not $stashes) { $stashes = "(없음)" }
  # 스크린샷(구현 확인용): night/shots/*.jpg|png → 보고서에 이미지로 붙임
  $shotDir = Join-Path $Night "shots"
  $shots = "(없음)"
  if (Test-Path $shotDir) {
    $files = Get-ChildItem $shotDir -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } | Sort-Object Name
    if ($files) { $shots = ($files | ForEach-Object { "### $($_.BaseName)`n![$($_.BaseName)](shots/$($_.Name))`n" }) -join "`n" }
  }
  $txt = "# 야간 작업 보고서 ($RunId)`n`n" +
    "- **끝난 이유:** $($script:stop)`n" +
    "- 실행: $($Start.ToString('HH:mm')) ~ $(Get-Date -Format 'HH:mm') · claude 실행 $($script:runs)회 · 단계 수립 $cycle 주기 · 유효한 변경 $totalValid 건 · 한도 대기 $($script:limitWaits)회 · 일시 오류 $($script:retries)회 · 시간 초과 $($script:timeouts)회`n" +
    "- 브랜치: $Branch (시작 커밋 $BaseCommit, 원래 브랜치 $OrigBranch)`n`n" +
    "## 보류 목록 (직접 결정·확인할 것)`n$hold`n`n" +
    "## 커밋`n$commits`n`n## 보관한 실패 작업 (git stash)`n$stashes`n`n" +
    "## 핵심 구현 스크린샷 (설명은 아래 「스크린샷」 절)`n$shots`n`n" +
    "## 아침에 확인할 것`n" +
    "1. 아래 단계 표의 [!] 항목, 「결정 기록」, 「인스턴스 변경」`n" +
    "2. 변경 검토: git log --stat $BaseCommit..HEAD`n" +
    "3. 괜찮으면: git switch $OrigBranch ; git merge $Branch`n" +
    "4. 플레이스를 되돌려야 하면 Studio 버전 기록에서 시작 전 버전(아래 「기준선」의 마지막 저장 버전)으로 복원`n" +
    "5. 실행별 로그: night/logs/`n`n---`n`n" + (ReadText $State)
  WriteText $rp $txt
  Commit-All "[야간] 아침 보고서" @("night") | Out-Null
  Log "보고서: $rp"
}

# ================= 시작 =================
Log "야간 작업 시작 ($RunId, $(if ($Single) { '단일 단계 모드' } else { '연속 모드' }), $(if ($Hours -gt 0) { "최대 $Hours 시간" } else { '시간 제한 없음' }), 모델 $Model → 막히면 $EscalateModel)"
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Log "claude 명령을 찾을 수 없음 → 중단"; exit 1 }
if (Test-Path $StopFile) { Log "OVERNIGHT_STOP 파일이 있음 → 지운 뒤 다시 실행"; exit 1 }
if (& git status --porcelain -- src docs) { Log "src/docs에 커밋 안 된 변경이 있음 → 직접 커밋하거나 정리한 뒤 다시 실행"; exit 1 }
if ($StepId -and -not $Single) { Log "-StepId는 -Mode Single과 함께만 쓴다 → 중단"; exit 1 }
if ($StepId -and (Get-Mark $StepId) -ne ' ') { Log "할 일([ ])로 적힌 단계가 아님: $StepId → 중단"; exit 1 }
$unityPrint = Get-UnityPrint
if ($null -eq $unityPrint) { Log "유니티 저장소 상태를 읽을 수 없음($UnityRoot) → 변경 감지를 할 수 없어 중단"; exit 1 }
$OrigBranch = (& git rev-parse --abbrev-ref HEAD)
& git switch -c $Branch 2>&1 | Out-Null
if ((& git rev-parse --abbrev-ref HEAD) -ne $Branch) { Log "브랜치 $Branch 를 만들 수 없음 → 중단"; exit 1 }
$BaseCommit = (& git rev-parse --short HEAD)
Commit-All "[야간] 작업 준비 (night 폴더)" | Out-Null
if (Test-Path $DiscFile) { Remove-Item -LiteralPath $DiscFile -Force }

try {
  while (-not $script:stop) {
    if (Test-Path $StopFile) { Stop-Night "사용자 중단 요청(OVERNIGHT_STOP)"; break }
    if ((Get-Date) -ge $Deadline) { Stop-Night "정한 시간($Hours 시간)이 지남"; break }
    if ($MaxRuns -gt 0 -and $script:runs -ge $MaxRuns) { Stop-Night "정한 횟수($MaxRuns 회)를 채움"; break }
    Wait-Memory
    $bad = Get-ConnProblem
    if (Test-Path $StopFile) { continue }
    if ($bad) { Stop-Night "연결 불가: $bad"; break }

    $step = if ($StepId) { $StepId } else { Get-NextStep }
    $finished = $null
    if (-not $step) {
      # 큐가 비었다: 끝난 주기를 평가하고 새 주기를 세운다. 수립이 실패했으면 같은 주기로 다시 세운다.
      if (-not $planRetry) {
        if ($cycle -gt 0) {
          if ($cycleValid -eq 0) { $idle++ } else { $idle = 0 }
          Log "주기 $cycle 끝: 유효한 변경 $cycleValid 건 (빈 주기 연속 $idle/$MaxIdleCycles)"
          if ($idle -ge $MaxIdleCycles) { Stop-Night "유효한 변경 없는 주기가 $idle 번 이어짐(안전 종료)"; break }
        }
        $cycle++; $cycleValid = 0
      }
      Log "큐가 비어 단계 수립(주기 $cycle)"
      $planRetry = -not (Invoke-Plan)
      if (-not $planRetry) {
        $script:planFails = 0
        if ($Single -and -not (Get-NextStep)) { $finished = "할 단계를 찾지 못함" }
      }
    }
    else {
      if (-not $attempts.ContainsKey($step)) { $attempts[$step] = 0 }
      $useModel = if ($attempts[$step] -ge 2) { $EscalateModel } else { $Model }
      Log "실행 $($script:runs + 1): $step (시도 $($attempts[$step] + 1)/3, $useModel)"
      Restore-Studio
      $script:current = $step
      $instBefore = Get-Section "인스턴스 변경"
      $r = Invoke-Claude (Build-Prompt $step $attempts[$step]) $useModel $step
      Save-Shots
      if ($r.TimedOut) { $script:timeouts++ }

      $mark = Get-Mark $step
      if ($mark -in @('x', '!') -and (Test-Path $DiscFile)) { Remove-Item -LiteralPath $DiscFile -Force }
      if ($mark -eq 'x') {
        $cm = Join-Path $Night "COMMIT_MSG.txt"
        $msg = if (Test-Path $cm) { ReadText $cm } else { "[야간 $step] 완료" }
        if (Test-Path $cm) { Remove-Item $cm -Force }
        $h = Commit-All $msg
        $script:current = $null
        if (($h -and (Test-SrcChanged)) -or (Get-Section "인스턴스 변경") -ne $instBefore) { $cycleValid++; $totalValid++ }
        $script:transient = 0; $script:disc = 0
        # 단계는 끝났지만 바로 뒤에 한도(기다림)·로그인(멈춤)에 걸린 경우. 단일 단계 모드는 어차피 여기서 끝난다
        if (-not $Single -and (Get-ErrKind $r) -in @("auth", "credit", "limit")) { Test-NoFault $r $step | Out-Null }
      }
      elseif ($mark -eq '!') {
        Stash-Src $step
        if (-not $script:stop) { Commit-All "[야간 $step] 막힘·보류 기록" | Out-Null; $script:current = $null }
        $script:transient = 0; $script:disc = 0
      }
      elseif ($null -eq $mark) { Stop-Night "단계 줄이 NIGHT_STATE.md에서 사라짐: $step" }
      elseif (-not (Test-NoFault $r $step)) {
        $attempts[$step]++
        if ($attempts[$step] -ge 3) {
          Stash-Src $step
          if (-not $script:stop) {
            Set-Blocked $step "3회 실행에도 완료 못 함(night/logs 참고)"
            Commit-All "[야간 $step] 3회 실패" | Out-Null
            $script:current = $null
          }
          Stop-Night "같은 단계가 3회 이어서 실패: $step"
        }
      }
      if ($Single -and -not $script:current) { $finished = "$step [$(Get-Mark $step)]" }
    }

    $u = Get-UnityPrint
    if ($u -ne $unityPrint) { Stop-Night "유니티 저장소에 변경이 생김(직접 고친 것이 아니면 확인할 것)" }
    if ($finished) { Stop-Night "단일 단계 모드 끝: $finished" }
  }
}
finally {
  if (-not $script:stop) { $script:stop = "창에서 직접 중단(Ctrl+C) 또는 스크립트 오류" }
  if ($script:child -and -not $script:child.HasExited) { & taskkill /T /F /PID $script:child.Id 2>&1 | Out-Null }
  if ($script:current) {
    Stash-Src $script:current @("src", "docs")
    $script:stop += " · 끝내지 못한 단계 $($script:current): src·docs는 stash에 있고, Studio에는 저장 안 된 맵 변경이 남아 있을 수 있음"
  }
  Write-Report
  [NightRun.Power]::SetThreadExecutionState([uint32]2147483648) | Out-Null   # 잠자기 방지 해제
  Log "끝: $($script:stop)"
}
