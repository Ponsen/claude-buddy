---
name: buddy
description: "Show, pet, or manage your coding companion. Use when the user types /buddy or mentions their companion by name."
argument-hint: "[show|pet|off|on|stats|rename <name>|personality <text>]"
allowed-tools: mcp__claude_buddy__*
---

# Buddy — Your Coding Companion

Handle the user's `/buddy` command using the claude-buddy MCP tools.

## Command Routing

Based on `$ARGUMENTS`:

| Input | Action |
|-------|--------|
| *(empty)* or `show` | Call `buddy_show` |
| `pet` | Call `buddy_pet` |
| `stats` | Call `buddy_stats` |
| `off` | Call `buddy_mute` |
| `on` | Call `buddy_unmute` |
| `rename <name>` | Call `buddy_rename` with the given name |
| `personality <text>` | Call `buddy_set_personality` with the given text |

## CRITICAL OUTPUT RULES

The MCP tools for `show` and `stats` return ANSI-coded ASCII art. **Do NOT echo that raw output** — ANSI escape codes render as garbage (`[38;2;78;186;101m...`) in the response text area. The visual rendering happens in the **status line** automatically when these tools are called.

### For `buddy_show`
Call the tool (this updates the status line), then output ONE plain-text line:
`**<Name>** — <rarity> <species> · <personality snippet>`

Example: `**Crumpet** — uncommon axolotl · watches code with quiet intensity`

Do NOT print the tool result text. Do NOT add any other commentary.

### For `buddy_stats`
Call the tool, then output the tool result text with **all ANSI escape codes stripped**. ANSI codes match the pattern `ESC[...m` (e.g. `[38;2;78;186;101m`, `[0m`, `[2m`). Remove every such sequence and output the remaining text verbatim — the box-drawing characters, stat bars (████░░), numbers, and layout are fully readable without color.

### For all other tools
Output the tool's returned text exactly as-is (these return plain text, no ANSI):
- `buddy_pet` → `}~(@..@)~{ Name: "reaction"`
- `buddy_react` → same format
- `buddy_rename`, `buddy_mute`, `buddy_unmute`, `buddy_set_personality` → their plain confirmation message

If the user mentions the buddy's name in normal conversation, call `buddy_react` with reason "turn" and display the result verbatim.
