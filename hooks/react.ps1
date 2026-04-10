#Requires -Version 5.1
# claude-buddy PostToolUse hook — PowerShell port of react.sh for Windows
# Detects errors, test failures, and large diffs in tool output.
# Writes reaction to ~/.claude-buddy/reaction.json for the status line.

$STATE_DIR     = Join-Path $HOME ".claude-buddy"
$REACTION_FILE = Join-Path $STATE_DIR "reaction.json"
$COMPANION_FILE = Join-Path $STATE_DIR "companion.json"
$COOLDOWN_FILE = Join-Path $STATE_DIR ".last_reaction"

if (-not (Test-Path $COMPANION_FILE)) { exit 0 }

$INPUT_RAW = [Console]::In.ReadToEnd()
if ([string]::IsNullOrEmpty($INPUT_RAW)) { exit 0 }

# Cooldown: max one reaction per 15 seconds
if (Test-Path $COOLDOWN_FILE) {
    $LAST    = (Get-Content $COOLDOWN_FILE -Raw -ErrorAction SilentlyContinue).Trim()
    $NOW_S   = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $lastVal = if ($LAST -match '^\d+$') { [long]$LAST } else { 0 }
    if (($NOW_S - $lastVal) -lt 15) { exit 0 }
}

$parsed = $INPUT_RAW | ConvertFrom-Json -ErrorAction SilentlyContinue
if ($null -eq $parsed) { exit 0 }

$RESULT = if ($null -ne $parsed.tool_result) { [string]$parsed.tool_result } else { "" }
if ([string]::IsNullOrEmpty($RESULT)) { exit 0 }

$companion = Get-Content $COMPANION_FILE -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction SilentlyContinue
if ($null -eq $companion) { exit 0 }

$REASON   = ""
$REACTION = ""

# ─── Detect test failures ─────────────────────────────────────────────────────
if ($RESULT -match '(?im)\b[1-9][0-9]* (failed|failing)\b|tests? failed|^FAIL(ED)?|✗|✘') {
    $REASON    = "test-fail"
    $REACTIONS = @(
        "*slow blink* ...that test.",
        "bold of you to assume that would pass.",
        "the tests are trying to tell you something.",
        "*sips tea* interesting."
    )
    $REACTION = $REACTIONS[(Get-Random -Maximum $REACTIONS.Length)]
}
# ─── Detect errors ────────────────────────────────────────────────────────────
elseif ($RESULT -match '(?im)\berror:|\bexception\b|\btraceback\b|\bpanicked at\b|\bfatal:|exit code [1-9]') {
    $REASON    = "error"
    $REACTIONS = @(
        "*head tilts* ...that doesn't look right.",
        "saw that one coming.",
        "*slow blink* the stack trace told you everything.",
        "*winces*"
    )
    $REACTION = $REACTIONS[(Get-Random -Maximum $REACTIONS.Length)]
}
# ─── Detect large diffs ───────────────────────────────────────────────────────
elseif ($RESULT -match '(?im)^\+.*[0-9]+ insertions|[0-9]+ files? changed') {
    $linesMatch = [regex]::Match($RESULT, '(\d+) insertions')
    $LINES      = if ($linesMatch.Success) { [int]$linesMatch.Groups[1].Value } else { 0 }
    if ($LINES -gt 80) {
        $REASON    = "large-diff"
        $REACTIONS = @(
            "that's... a lot of changes.",
            "*counts lines* are you refactoring or rewriting?",
            "might want to split that PR.",
            "bold move. let's see if CI agrees."
        )
        $REACTION = $REACTIONS[(Get-Random -Maximum $REACTIONS.Length)]
    }
}

if (-not [string]::IsNullOrEmpty($REASON)) {
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    New-Item -ItemType Directory -Force -Path $STATE_DIR | Out-Null
    $NOW_S = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    [System.IO.File]::WriteAllText($COOLDOWN_FILE, "$NOW_S", $utf8NoBom)

    $tsMs        = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $reactionObj = [PSCustomObject]@{ reaction = $REACTION; timestamp = $tsMs; reason = $REASON }
    $reactionJson = $reactionObj | ConvertTo-Json -Compress
    [System.IO.File]::WriteAllText($REACTION_FILE, $reactionJson, $utf8NoBom)

    $statusFile = Join-Path $STATE_DIR "status.json"
    if (Test-Path $statusFile) {
        $status = Get-Content $statusFile -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction SilentlyContinue
        if ($null -ne $status) {
            $status | Add-Member -MemberType NoteProperty -Name "reaction" -Value $REACTION -Force
            $statusJson = $status | ConvertTo-Json -Compress -Depth 10
            [System.IO.File]::WriteAllText($statusFile, $statusJson, $utf8NoBom)
        }
    }
}

exit 0
