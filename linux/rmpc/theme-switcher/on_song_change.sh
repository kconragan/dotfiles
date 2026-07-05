#!/usr/bin/env bash
#
# rmpc Dynamic Theme Generator - on_song_change hook
#
# This script is triggered by rmpc when a song changes. It extracts album art,
# analyzes dominant colors using K-means clustering, and generates a theme file
# that rmpc automatically reloads.
#
# Requirements:
#   - rmpc-theme-gen binary in PATH
#   - rmpc with enable_config_hot_reload: true
#
# Environment variables provided by rmpc:
#   $FILE, $ARTIST, $TITLE, $ALBUM, $PID, etc.
# Optional overrides:
#   RMPC_THEME_GEN_DISABLE_SCROLLBAR=1 to omit scrollbar block from generated themes
#

set -euo pipefail

# Configuration
TMP_DIR="/tmp/rmpc"
THEME_DIR="$HOME/.config/rmpc/themes"
LOG_FILE="$HOME/.config/rmpc/theme-switcher.log"
BINARY_PATH="${RMPC_THEME_GEN_PATH:-rmpc-theme-gen}"

# Optional toggles
SCROLLBAR_ARGS=()
case "${RMPC_THEME_GEN_DISABLE_SCROLLBAR:-0}" in
    1|true|TRUE|True|yes|YES)
        SCROLLBAR_ARGS+=("--disable-scrollbar")
        ;;
esac

# Ensure directories exist
mkdir -p "$TMP_DIR" "$THEME_DIR"

# Hash cache for album art
HASH_FILE="$HOME/.config/rmpc/theme-switcher/.last_art.sha256"
SKIP_COUNT_FILE="$HOME/.config/rmpc/theme-switcher/.skip_count"

# Helper: sha256 of a file (portable)
sha256_of() {
    local f="$1"
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$f" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$f" | awk '{print $1}'
    else
        # No hashing tool available; return empty to disable short-circuit
        echo ""
    fi
}

# Logging helper
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

log "========== Song Change Detected =========="
log "File: ${FILE:-unknown}"
log "Artist: ${ARTIST:-unknown}"
log "Title: ${TITLE:-unknown}"

# State management: skip if same song
LAST_FILE=$(cat "$TMP_DIR/last_song_file" 2>/dev/null || echo "")
if [ "$FILE" = "$LAST_FILE" ]; then
    log "Same song as previous, skipping theme generation"
    exit 0
fi

# Update state file
echo "$FILE" > "$TMP_DIR/last_song_file"

# Extract album art
log "Extracting album art..."
if ! rmpc albumart --output "$TMP_DIR/current_cover" >> "$LOG_FILE" 2>&1; then
    log "ERROR: Album art extraction failed"
    exit 0  # Exit silently, don't disrupt playback
fi

# Verify album art file exists and is non-empty
if [ ! -s "$TMP_DIR/current_cover" ]; then
    log "ERROR: Album art file is empty or does not exist"
    exit 0
fi

log "Album art extracted successfully"

# Detect image format and add proper extension
# The image crate needs file extensions for format detection
COVER_PATH="$TMP_DIR/current_cover"
MIME_TYPE=$(file --mime-type -b "$COVER_PATH" 2>/dev/null || echo "unknown")
case "$MIME_TYPE" in
    image/jpeg)
        COVER_WITH_EXT="$TMP_DIR/current_cover.jpg"
        ;;
    image/png)
        COVER_WITH_EXT="$TMP_DIR/current_cover.png"
        ;;
    image/webp)
        COVER_WITH_EXT="$TMP_DIR/current_cover.webp"
        ;;
    *)
        # Default to .jpg if format unknown
        log "WARNING: Unknown image format '$MIME_TYPE', defaulting to .jpg"
        COVER_WITH_EXT="$TMP_DIR/current_cover.jpg"
        ;;
esac

# Copy to path with extension if different
if [ "$COVER_PATH" != "$COVER_WITH_EXT" ]; then
    cp "$COVER_PATH" "$COVER_WITH_EXT"
fi

# Short-circuit: skip generation if album art is unchanged
if [ "${RMPC_THEME_FORCE:-0}" != "1" ] && [ "${RMPC_THEME_FORCE:-0}" != "true" ]; then
    CUR_HASH=$(sha256_of "$COVER_WITH_EXT")
    if [ -n "$CUR_HASH" ]; then
        PREV_HASH=$(cat "$HASH_FILE" 2>/dev/null || echo "")
        if [ "$CUR_HASH" = "$PREV_HASH" ]; then
            # Increment skip counter for observability
            SKIPS=$(cat "$SKIP_COUNT_FILE" 2>/dev/null || echo 0)
            SKIPS=$((SKIPS + 1))
            echo "$SKIPS" > "$SKIP_COUNT_FILE" || true
            log "Album art hash unchanged; skipping theme generation (skip_count=$SKIPS)"
            # Still update last_song_file to avoid repeated work on next event
            echo "$FILE" > "$TMP_DIR/last_song_file"
            exit 0
        fi
        echo "$CUR_HASH" > "$HASH_FILE" || true
    else
        log "WARNING: No sha256 tool found; proceeding without hash short-circuit"
    fi
else
    log "Force flag set (RMPC_THEME_FORCE); bypassing hash short-circuit"
fi

# Generate theme
log "Generating theme (format: $MIME_TYPE)..."
GENERATOR_CMD=(
    "$BINARY_PATH"
    --image "$COVER_WITH_EXT"
    --k 50
    --space CIELAB
    --output "$TMP_DIR/clusters.json"
)

if ! "${GENERATOR_CMD[@]}" >> "$LOG_FILE" 2>&1; then
    log "ERROR: Cluster analysis failed"
    exit 0
fi

log "Cluster analysis complete"

# Write minimal theme: only cava bars and row highlights use album art colors;
# everything else falls back to rmpc defaults (dark system theme)
if command -v jq >/dev/null 2>&1 && [ -s "$TMP_DIR/clusters.json" ]; then
    # Accent: score = (sat × val) × share^0.3 — balances chromatic intensity with dominance.
    # Cube-root dampens share so a 1% vivid accent beats a 3% muted neutral, but a 10%
    # dominant hue beats a 0.5% sliver even if the sliver is more saturated.
    read -r ACCENT_R ACCENT_G ACCENT_B ACCENT_L < <(jq -r '
      [.clusters[] | select(.hsv[1] > 0.15 and .hsv[2] > 0.15)] |
      sort_by(-((.hsv[1] * .hsv[2]) * pow(.share; 0.3))) |
      .[0] |
      "\(.rgb.r) \(.rgb.g) \(.rgb.b) \(.lab[0])"
    ' "$TMP_DIR/clusters.json" 2>/dev/null)

    if [ -n "$ACCENT_R" ]; then
        PLAYING_BG="rgb($ACCENT_R, $ACCENT_G, $ACCENT_B)"

        # Gradient: dark (40%) → vivid (accent) → light (accent + 50% toward white)
        DARK_R=$(awk "BEGIN{printf \"%d\", $ACCENT_R * 0.40}")
        DARK_G=$(awk "BEGIN{printf \"%d\", $ACCENT_G * 0.40}")
        DARK_B=$(awk "BEGIN{printf \"%d\", $ACCENT_B * 0.40}")
        LIGHT_R=$(awk "BEGIN{printf \"%d\", $ACCENT_R + (255 - $ACCENT_R) * 0.50}")
        LIGHT_G=$(awk "BEGIN{printf \"%d\", $ACCENT_G + (255 - $ACCENT_G) * 0.50}")
        LIGHT_B=$(awk "BEGIN{printf \"%d\", $ACCENT_B + (255 - $ACCENT_B) * 0.50}")
        COLOR_0="rgb($DARK_R, $DARK_G, $DARK_B)"
        COLOR_50="rgb($ACCENT_R, $ACCENT_G, $ACCENT_B)"
        COLOR_100="rgb($LIGHT_R, $LIGHT_G, $LIGHT_B)"

        # Cursor highlight: same hue at ~55% brightness
        CURSOR_R=$(awk "BEGIN{printf \"%d\", $ACCENT_R * 0.55}")
        CURSOR_G=$(awk "BEGIN{printf \"%d\", $ACCENT_G * 0.55}")
        CURSOR_B=$(awk "BEGIN{printf \"%d\", $ACCENT_B * 0.55}")
        CURSOR_BG="rgb($CURSOR_R, $CURSOR_G, $CURSOR_B)"

        # White fg on dark accent (L < 60), black on light
        if awk "BEGIN{exit !($ACCENT_L < 60)}"; then
            ACCENT_FG="rgb(240, 240, 240)"
        else
            ACCENT_FG="rgb(15, 15, 15)"
        fi

        {
            cat "$HOME/.config/rmpc/base-theme.ron"
            cat << THEME_EOF
    progress_bar: (
        symbols: ["█", "█", "█", " ", "█"],
        track_style: None,
        elapsed_style: (fg: "$CURSOR_BG"),
        thumb_style: (fg: "$CURSOR_BG"),
        use_track_when_empty: true,
    ),
    scrollbar: (
        symbols: ["│", "█", "▲", "▼"],
        track_style: (),
        ends_style: (),
        thumb_style: (fg: "$CURSOR_BG"),
    ),
    highlighted_item_style: (fg: "$ACCENT_FG", bg: "$PLAYING_BG", modifiers: "Bold"),
    current_item_style: (fg: "$ACCENT_FG", bg: "$CURSOR_BG"),
    cava: (
        bar_symbols: ['▁', '▂', '▃', '▄', '▅', '▆', '▇', '█'],
        bar_width: 1,
        bar_spacing: 1,
        orientation: Bottom,
        bar_color: Gradient({
            0:   "$COLOR_0",
            50:  "$COLOR_50",
            100: "$COLOR_100",
        }),
    ),
)
THEME_EOF
        } > "$THEME_DIR/current-song.ron"
        log "Theme written: bars=$COLOR_0->$COLOR_100, playing=$PLAYING_BG cursor=$CURSOR_BG"
        rmpc remote ${PID:+--pid "$PID"} set theme "$THEME_DIR/current-song.ron" >> "$LOG_FILE" 2>&1 || true
    else
        log "WARNING: Not enough cluster data; skipping theme write"
    fi
else
    log "WARNING: jq unavailable or clusters.json missing; no theme written"
fi

# Optional: Set terminal default background (OSC 11) to match theme background
case "${RMPC_THEME_SET_TERM_BG:-0}" in
    1|true|TRUE|True|yes|YES)
        BG_COLOR=$(grep -m1 'background_color:' "$THEME_DIR/current-song.ron" | sed -E 's/.*"(#[0-9a-fA-F]{6,8})".*/\1/')
        if [ -n "$BG_COLOR" ]; then
            if [ -w /dev/tty ]; then
                printf "\e]11;%s\e\\" "$BG_COLOR" > /dev/tty 2>>"$LOG_FILE" || true
                log "Set terminal default background via OSC 11 to $BG_COLOR"
            else
                log "WARNING: /dev/tty not writable; skipped OSC 11 background update"
            fi
        else
            log "WARNING: Could not parse background_color from theme; skipped OSC 11 update"
        fi
        ;;
esac

# Optional: Send status notification to rmpc
if [ -n "${PID:-}" ]; then
    rmpc remote --pid "$PID" status "Theme updated: ${ARTIST:-Unknown} - ${TITLE:-Unknown}" --level info >> "$LOG_FILE" 2>&1 || true
fi

log "========== Theme Update Complete ==========
"
