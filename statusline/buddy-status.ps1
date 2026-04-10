#Requires -Version 5.1
# claude-buddy status line — animated, right-aligned multi-line companion
# PowerShell port of buddy-status.sh for Windows
#
# Animation matches the original:
#   - 500ms per tick, sequence: [0,0,0,0,1,0,0,0,-1,0,0,2,0,0,0]
#   - Frame -1 = blink (eyes replaced with "-")
#   - Frames 0,1,2 = the 3 idle art variants per species
#   - refreshInterval: 1s in settings.json cycles the animation
#
# Uses Braille Blank (U+2800) for padding — survives JS .trim()

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$STATE     = Join-Path $HOME ".claude-buddy\status.json"
$COMPANION = Join-Path $HOME ".claude-buddy\companion.json"

if (-not (Test-Path $STATE))     { exit 0 }
if (-not (Test-Path $COMPANION)) { exit 0 }

$stateJson     = Get-Content $STATE     -Raw -Encoding UTF8 | ConvertFrom-Json
$companionJson = Get-Content $COMPANION -Raw -Encoding UTF8 | ConvertFrom-Json

$MUTED = if ($null -ne $stateJson.muted) { [bool]$stateJson.muted } else { $false }
if ($MUTED) { exit 0 }

$NAME = if ($null -ne $stateJson.name) { [string]$stateJson.name } else { "" }
if ([string]::IsNullOrEmpty($NAME)) { exit 0 }

$SPECIES  = if ($null -ne $stateJson.species)  { [string]$stateJson.species  } else { "" }
$HAT      = if ($null -ne $stateJson.hat)      { [string]$stateJson.hat      } else { "none" }
$RARITY   = if ($null -ne $stateJson.rarity)   { [string]$stateJson.rarity   } else { "common" }
$REACTION = if ($null -ne $stateJson.reaction) { [string]$stateJson.reaction } else { "" }
$E        = if ($null -ne $companionJson.bones -and $null -ne $companionJson.bones.eye) {
    [string]$companionJson.bones.eye
} else { [char]0xB0 }  # °

# ─── Animation: frame from timestamp ─────────────────────────────────────────
$SEQ       = @(0, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 2, 0, 0, 0)
$SEQ_LEN   = $SEQ.Length
$NOW_S     = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$FRAME_IDX = [int]($NOW_S % $SEQ_LEN)
$FRAME     = [int]$SEQ[$FRAME_IDX]

$BLINK = $false
if ($FRAME -eq -1) { $BLINK = $true; $FRAME = 0 }

# ─── Rarity color ─────────────────────────────────────────────────────────────
$ESC = [char]27
$NC  = "$ESC[0m"
$DIM = "$ESC[2;3m"
$C   = switch ($RARITY) {
    "common"    { "$ESC[38;2;153;153;153m" }
    "uncommon"  { "$ESC[38;2;78;186;101m"  }
    "rare"      { "$ESC[38;2;177;185;249m" }
    "epic"      { "$ESC[38;2;175;135;255m" }
    "legendary" { "$ESC[38;2;255;193;7m"   }
    default     { "$ESC[0m" }
}

$B = [string][char]0x2800  # Braille Blank U+2800

# ─── Terminal width ───────────────────────────────────────────────────────────
$COLS = 0
try { $COLS = [Console]::WindowWidth } catch {}
if ($COLS -lt 40) { try { $COLS = [int]$env:COLUMNS } catch {} }
if ($COLS -lt 40) { $COLS = 125 }

# ─── Species art: 3 frames each ───────────────────────────────────────────────
$L1 = ""; $L2 = ""; $L3 = ""; $L4 = ""

switch ($SPECIES) {
    "duck" {
        switch ($FRAME) {
            0 { $L1 = "   __";    $L2 = " <($E )___";  $L3 = "  (  ._>";  $L4 = "   ``--'"  }
            1 { $L1 = "   __";    $L2 = " <($E )___";  $L3 = "  (  ._>";  $L4 = "   ``--'~" }
            2 { $L1 = "   __";    $L2 = " <($E )___";  $L3 = "  (  .__>"; $L4 = "   ``--'"  }
        }
    }
    "goose" {
        switch ($FRAME) {
            0 { $L1 = "  ($E>";   $L2 = "   ||"; $L3 = " _(__)_"; $L4 = "  ^^^^" }
            1 { $L1 = " ($E>";    $L2 = "   ||"; $L3 = " _(__)_"; $L4 = "  ^^^^" }
            2 { $L1 = "  ($E>>"; $L2 = "   ||"; $L3 = " _(__)_"; $L4 = "  ^^^^" }
        }
    }
    "blob" {
        switch ($FRAME) {
            0 { $L1 = " .----.";  $L2 = "( $E  $E )"; $L3 = "(      )";  $L4 = " ``----'"  }
            1 { $L1 = ".------."; $L2 = "( $E  $E )"; $L3 = "(       )"; $L4 = "``------'" }
            2 { $L1 = "  .--."  ; $L2 = " ($E  $E)";  $L3 = " (    )";   $L4 = "  ``--'"   }
        }
    }
    "cat" {
        switch ($FRAME) {
            0 { $L1 = " /\_/\"; $L2 = "( $E   $E)"; $L3 = "(  ω  )"; $L4 = '(")_(")'  }
            1 { $L1 = " /\_/\"; $L2 = "( $E   $E)"; $L3 = "(  ω  )"; $L4 = '(")_(")~' }
            2 { $L1 = " /\-/\"; $L2 = "( $E   $E)"; $L3 = "(  ω  )"; $L4 = '(")_(")'  }
        }
    }
    "dragon" {
        switch ($FRAME) {
            0 { $L1 = "/^\  /^\"; $L2 = "< $E  $E >"; $L3 = "(  ~~  )"; $L4 = " ``-vvvv-'" }
            1 { $L1 = "/^\  /^\"; $L2 = "< $E  $E >"; $L3 = "(      )"; $L4 = " ``-vvvv-'" }
            2 { $L1 = "/^\  /^\"; $L2 = "< $E  $E >"; $L3 = "(  ~~  )"; $L4 = " ``-vvvv-'" }
        }
    }
    "octopus" {
        switch ($FRAME) {
            0 { $L1 = " .----."; $L2 = "( $E  $E )"; $L3 = "(______)"; $L4 = "/\/\/\/\" }
            1 { $L1 = " .----."; $L2 = "( $E  $E )"; $L3 = "(______)"; $L4 = "\/\/\/\/" }
            2 { $L1 = " .----."; $L2 = "( $E  $E )"; $L3 = "(______)"; $L4 = "/\/\/\/\" }
        }
    }
    "owl" {
        switch ($FRAME) {
            0 { $L1 = " /\  /\"; $L2 = "(($E)($E))"; $L3 = "(  ><  )"; $L4 = " ``----'" }
            1 { $L1 = " /\  /\"; $L2 = "(($E)($E))"; $L3 = "(  ><  )"; $L4 = " .----." }
            2 { $L1 = " /\  /\"; $L2 = "(($E)(-))";  $L3 = "(  ><  )"; $L4 = " ``----'" }
        }
    }
    "penguin" {
        switch ($FRAME) {
            0 { $L1 = " .---."; $L2 = " ($E>$E)"; $L3 = "/(   )\"; $L4 = " ``---'" }
            1 { $L1 = " .---."; $L2 = " ($E>$E)"; $L3 = "|(   )|"; $L4 = " ``---'" }
            2 { $L1 = " .---."; $L2 = " ($E>$E)"; $L3 = "/(   )\"; $L4 = " ``---'" }
        }
    }
    "turtle" {
        switch ($FRAME) {
            0 { $L1 = " _,--._"; $L2 = "( $E  $E )"; $L3 = "[______]"; $L4 = "````    ````" }
            1 { $L1 = " _,--._"; $L2 = "( $E  $E )"; $L3 = "[______]"; $L4 = " ````  ````"  }
            2 { $L1 = " _,--._"; $L2 = "( $E  $E )"; $L3 = "[======]"; $L4 = "````    ````" }
        }
    }
    "snail" {
        switch ($FRAME) {
            0 { $L1 = "$E   .--." ; $L2 = "\  ( @ )"; $L3 = " \_``--'"; $L4 = "~~~~~~~" }
            1 { $L1 = " $E  .--." ; $L2 = "|  ( @ )"; $L3 = " \_``--'"; $L4 = "~~~~~~~" }
            2 { $L1 = "$E   .--." ; $L2 = "\  ( @ )"; $L3 = " \_``--'"; $L4 = " ~~~~~~" }
        }
    }
    "ghost" {
        switch ($FRAME) {
            0 { $L1 = " .----."; $L2 = "/ $E  $E \"; $L3 = "|      |"; $L4 = "~``~````~``~"  }
            1 { $L1 = " .----."; $L2 = "/ $E  $E \"; $L3 = "|      |"; $L4 = "``~``~~``~``" }
            2 { $L1 = " .----."; $L2 = "/ $E  $E \"; $L3 = "|      |"; $L4 = "~~``~~``~~"   }
        }
    }
    "axolotl" {
        switch ($FRAME) {
            0 { $L1 = "}~(____)~{"; $L2 = "}~($E..$E)~{"; $L3 = " (.--.)"; $L4 = " (_/\_)" }
            1 { $L1 = "~}(____){~"; $L2 = "~}($E..$E){~"; $L3 = " (.--.)"; $L4 = " (_/\_)" }
            2 { $L1 = "}~(____)~{"; $L2 = "}~($E..$E)~{"; $L3 = " ( -- )"; $L4 = " ~_/\_~" }
        }
    }
    "capybara" {
        switch ($FRAME) {
            0 { $L1 = "n______n"; $L2 = "( $E    $E )"; $L3 = "(  oo  )"; $L4 = "``------'" }
            1 { $L1 = "n______n"; $L2 = "( $E    $E )"; $L3 = "(  Oo  )"; $L4 = "``------'" }
            2 { $L1 = "u______n"; $L2 = "( $E    $E )"; $L3 = "(  oo  )"; $L4 = "``------'" }
        }
    }
    "cactus" {
        switch ($FRAME) {
            0 { $L1 = "n ____ n"; $L2 = "||$E  $E||"; $L3 = "|_|  |_|"; $L4 = "  |  |" }
            1 { $L1 = "  ____";   $L2 = "n|$E  $E|n"; $L3 = "|_|  |_|"; $L4 = "  |  |" }
            2 { $L1 = "n ____ n"; $L2 = "||$E  $E||"; $L3 = "|_|  |_|"; $L4 = "  |  |" }
        }
    }
    "robot" {
        switch ($FRAME) {
            0 { $L1 = " .[||]."; $L2 = "[ $E  $E ]"; $L3 = "[ ==== ]"; $L4 = "``------'" }
            1 { $L1 = " .[||]."; $L2 = "[ $E  $E ]"; $L3 = "[ -==- ]"; $L4 = "``------'" }
            2 { $L1 = " .[||]."; $L2 = "[ $E  $E ]"; $L3 = "[ ==== ]"; $L4 = "``------'" }
        }
    }
    "rabbit" {
        switch ($FRAME) {
            0 { $L1 = " (\__/)"; $L2 = "( $E  $E )"; $L3 = "=(  ..  )="; $L4 = '(")__(")' }
            1 { $L1 = " (|__/)"; $L2 = "( $E  $E )"; $L3 = "=(  ..  )="; $L4 = '(")__(")' }
            2 { $L1 = " (\__/)"; $L2 = "( $E  $E )"; $L3 = "=( .  . )="; $L4 = '(")__(")' }
        }
    }
    "mushroom" {
        switch ($FRAME) {
            0 { $L1 = "-o-OO-o-"; $L2 = "(________)"; $L3 = "  |$E$E|"; $L4 = "  |__|" }
            1 { $L1 = "-O-oo-O-"; $L2 = "(________)"; $L3 = "  |$E$E|"; $L4 = "  |__|" }
            2 { $L1 = "-o-OO-o-"; $L2 = "(________)"; $L3 = "  |$E$E|"; $L4 = "  |__|" }
        }
    }
    "chonk" {
        switch ($FRAME) {
            0 { $L1 = "/\    /\"; $L2 = "( $E    $E )"; $L3 = "(  ..  )"; $L4 = "``------'"  }
            1 { $L1 = "/\    /|"; $L2 = "( $E    $E )"; $L3 = "(  ..  )"; $L4 = "``------'"  }
            2 { $L1 = "/\    /\"; $L2 = "( $E    $E )"; $L3 = "(  ..  )"; $L4 = "``------'~" }
        }
    }
    default {
        $L1 = "($E$E)"; $L2 = "(  )"; $L3 = ""; $L4 = ""
    }
}

# ─── Blink: replace eyes with "-" ─────────────────────────────────────────────
if ($BLINK) {
    $L1 = $L1.Replace($E, "-")
    $L2 = $L2.Replace($E, "-")
    $L3 = $L3.Replace($E, "-")
    $L4 = $L4.Replace($E, "-")
}

# ─── Hat ──────────────────────────────────────────────────────────────────────
$HAT_LINE = ""
switch ($HAT) {
    "crown"     { $HAT_LINE = " \^^^/" }
    "tophat"    { $HAT_LINE = " [___]" }
    "propeller" { $HAT_LINE = "  -+-"  }
    "halo"      { $HAT_LINE = " (   )" }
    "wizard"    { $HAT_LINE = "  /^\" }
    "beanie"    { $HAT_LINE = " (___)" }
    "tinyduck"  { $HAT_LINE = "  ,>"   }
}

# ─── Reaction bubble ──────────────────────────────────────────────────────────
$BUBBLE_TEXT = ""
if (-not [string]::IsNullOrEmpty($REACTION) -and $REACTION -ne "null") {
    $BUBBLE_TEXT = $REACTION
}

# ─── Word-wrap bubble text ────────────────────────────────────────────────────
$INNER_W    = 28
$TEXT_LINES = @()
if (-not [string]::IsNullOrEmpty($BUBBLE_TEXT)) {
    $WORDS    = $BUBBLE_TEXT -split '\s+'
    $CUR_LINE = ""
    foreach ($word in $WORDS) {
        if ([string]::IsNullOrEmpty($CUR_LINE)) {
            $CUR_LINE = $word
        } elseif (($CUR_LINE.Length + 1 + $word.Length) -le $INNER_W) {
            $CUR_LINE = "$CUR_LINE $word"
        } else {
            $TEXT_LINES += $CUR_LINE
            $CUR_LINE = $word
        }
    }
    if (-not [string]::IsNullOrEmpty($CUR_LINE)) { $TEXT_LINES += $CUR_LINE }
}

# ─── Build bubble box ─────────────────────────────────────────────────────────
$BOX_W        = $INNER_W + 4
$BUBBLE_LINES = @()
$BUBBLE_TYPES = @()
$TEXT_COUNT   = $TEXT_LINES.Count

if ($TEXT_COUNT -gt 0) {
    $BORDER       = '-' * ($BOX_W - 2)
    $BUBBLE_LINES += ".$BORDER."
    $BUBBLE_TYPES += "border"
    foreach ($tl in $TEXT_LINES) {
        $tpad     = $INNER_W - $tl.Length
        if ($tpad -lt 0) { $tpad = 0 }
        $padding  = ' ' * $tpad
        $BUBBLE_LINES += "| $tl$padding |"
        $BUBBLE_TYPES += "text"
    }
    $BUBBLE_LINES += "``$BORDER'"
    $BUBBLE_TYPES += "border"
}

# ─── Build art lines ──────────────────────────────────────────────────────────
$ART_LINES = @($L1, $L2, $L3)
if (-not [string]::IsNullOrEmpty($L4)) { $ART_LINES += $L4 }

$NAME_LEN  = $NAME.Length
$ART_CENTER = 4
$NAME_PAD  = $ART_CENTER - [int]($NAME_LEN / 2)
if ($NAME_PAD -lt 0) { $NAME_PAD = 0 }
$NAME_LINE = (' ' * $NAME_PAD) + $NAME

$ALL_LINES  = @()
$ALL_COLORS = @()
if (-not [string]::IsNullOrEmpty($HAT_LINE)) {
    $ALL_LINES  += $HAT_LINE
    $ALL_COLORS += $C
}
foreach ($line in $ART_LINES) {
    $ALL_LINES  += $line
    $ALL_COLORS += $C
}
$ALL_LINES  += $NAME_LINE
$ALL_COLORS += $DIM

$ART_W     = 14
$ART_COUNT = $ALL_LINES.Count

# ─── Right-align with bubble box to the left ──────────────────────────────────
$GAP          = 2
$BUBBLE_COUNT = $BUBBLE_LINES.Count
if ($BUBBLE_COUNT -gt 0) {
    $TOTAL_W = $BOX_W + $GAP + $ART_W
} else {
    $TOTAL_W = $ART_W
}
$MARGIN = 8
$PAD    = $COLS - $TOTAL_W - $MARGIN
if ($PAD -lt 0) { $PAD = 0 }

$SPACER = $B + (' ' * $PAD)

# Vertically center bubble box on the art
$BUBBLE_START = 0
if ($BUBBLE_COUNT -gt 0 -and $BUBBLE_COUNT -lt $ART_COUNT) {
    $BUBBLE_START = [int](($ART_COUNT - $BUBBLE_COUNT) / 2)
}

# Connector line: middle text row points to buddy's mouth
$CONNECTOR_BI = -1
if ($BUBBLE_COUNT -gt 2) {
    $FIRST_TEXT   = 1
    $LAST_TEXT    = $BUBBLE_COUNT - 2
    $CONNECTOR_BI = [int](($FIRST_TEXT + $LAST_TEXT) / 2)
}

# ─── Output: merged bubble + art per line ─────────────────────────────────────
for ($i = 0; $i -lt $ART_COUNT; $i++) {
    $art_part = "$($ALL_COLORS[$i])$($ALL_LINES[$i])$NC"

    if ($BUBBLE_COUNT -gt 0) {
        $bi = $i - $BUBBLE_START
        if ($bi -ge 0 -and $bi -lt $BUBBLE_COUNT) {
            $bline = $BUBBLE_LINES[$bi]
            $btype = $BUBBLE_TYPES[$bi]

            if ($bi -eq $CONNECTOR_BI) {
                $gapStr = "${C}--${NC} "
            } else {
                $gapStr = "   "
            }

            if ($btype -eq "border") {
                [Console]::WriteLine("$SPACER${C}${bline}${NC}${gapStr}${art_part}")
            } else {
                $pipe_l = $bline.Substring(0, 1)
                $pipe_r = $bline.Substring($bline.Length - 1)
                $inner  = $bline.Substring(1, $bline.Length - 2)
                [Console]::WriteLine("$SPACER${C}${pipe_l}${NC}${DIM}${inner}${NC}${C}${pipe_r}${NC}${gapStr}${art_part}")
            }
        } else {
            $empty = ' ' * $BOX_W
            [Console]::WriteLine("$SPACER${empty}   ${art_part}")
        }
    } else {
        [Console]::WriteLine("$SPACER${art_part}")
    }
}

exit 0
