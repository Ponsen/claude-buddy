#Requires -Version 5.1
# buddy-comment Stop hook — PowerShell port of buddy-comment.sh for Windows
# Extracts hidden buddy comment from Claude's response.
# Claude writes: <!-- buddy: *adjusts tophat* nice code -->
# This hook extracts it and updates the status line bubble.

$STATE_DIR    = Join-Path $HOME ".claude-buddy"
$STATUS_FILE  = Join-Path $STATE_DIR "status.json"
$COOLDOWN_FILE = Join-Path $STATE_DIR ".last_comment"

if (-not (Test-Path $STATUS_FILE)) { exit 0 }

$INPUT_RAW = [Console]::In.ReadToEnd()
if ([string]::IsNullOrEmpty($INPUT_RAW)) { exit 0 }

$parsed = $INPUT_RAW | ConvertFrom-Json -ErrorAction SilentlyContinue
if ($null -eq $parsed) { exit 0 }

$MSG = if ($null -ne $parsed.last_assistant_message) { [string]$parsed.last_assistant_message } else { "" }
if ([string]::IsNullOrEmpty($MSG)) { exit 0 }

# Extract <!-- buddy: ... --> comment
$match = [regex]::Match($MSG, '<!--\s*buddy:\s*(.+?)\s*-->')
if (-not $match.Success) { exit 0 }
$COMMENT = $match.Groups[1].Value.Trim()
if ([string]::IsNullOrEmpty($COMMENT)) { exit 0 }

# Cooldown: 20 seconds
if (Test-Path $COOLDOWN_FILE) {
    $LAST    = (Get-Content $COOLDOWN_FILE -Raw -ErrorAction SilentlyContinue).Trim()
    $NOW_S   = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $lastVal = if ($LAST -match '^\d+$') { [long]$LAST } else { 0 }
    if (($NOW_S - $lastVal) -lt 20) { exit 0 }
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
New-Item -ItemType Directory -Force -Path $STATE_DIR | Out-Null
$NOW_S = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
[System.IO.File]::WriteAllText($COOLDOWN_FILE, "$NOW_S", $utf8NoBom)

# Update status.json with the reaction
$status = Get-Content $STATUS_FILE -Raw -Encoding UTF8 | ConvertFrom-Json
$status | Add-Member -MemberType NoteProperty -Name "reaction" -Value $COMMENT -Force
$statusJson = $status | ConvertTo-Json -Compress -Depth 10
[System.IO.File]::WriteAllText($STATUS_FILE, $statusJson, $utf8NoBom)

# Write reaction.json
$tsMs        = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$reactionObj = [PSCustomObject]@{ reaction = $COMMENT; timestamp = $tsMs; reason = "turn" }
$reactionJson = $reactionObj | ConvertTo-Json -Compress
[System.IO.File]::WriteAllText((Join-Path $STATE_DIR "reaction.json"), $reactionJson, $utf8NoBom)

exit 0
