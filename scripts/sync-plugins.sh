#!/bin/bash
#
# Script: sync-plugins.sh
# Purpose: Sync Claude Code plugins based on desired_plugins.json
# Usage: ./scripts/sync-plugins.sh [--dry-run] [--target TARGET]
#
# Prerequisites:
#   - Claude Code CLI installed
#   - marketplaces/known_marketplaces.json configured
#   - plugins/desired_plugins.json configured
#
# Targets:
#   all      - Sync all plugins (default)
#   core     - Core plugins only
#   accesso  - Accesso plugins only
#
# Examples:
#   ./scripts/sync-plugins.sh                    # Sync all
#   ./scripts/sync-plugins.sh --dry-run          # Preview changes
#
# PRD Reference: Plugin PRD Section 7.2, 11.4

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

# Convert to Windows path format if on MSYS/Git-bash (jq needs Windows paths)
if [[ "$(uname -s)" == MINGW* ]] || [[ "$(uname -s)" == MSYS* ]]; then
    REPO_ROOT="$(cygpath -m "$REPO_ROOT")"
fi

MARKETPLACES_FILE="$REPO_ROOT/marketplaces/known_marketplaces.json"
PLUGINS_FILE="$REPO_ROOT/plugins/desired_plugins.json"

# Options
DRY_RUN=false
TARGET="all"

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
log_action() { echo -e "${BLUE}[ACTION]${NC} $1"; }

show_help() {
    cat << EOF
Usage: ./scripts/sync-plugins.sh [OPTIONS]

Sync Claude Code plugins based on configuration files.

Options:
  -h, --help      Show this help message
  --dry-run       Preview changes without applying
  --target TARGET Sync specific category (all, core, accesso, productivity)

Configuration files:
  Marketplaces: $MARKETPLACES_FILE
  Plugins:      $PLUGINS_FILE

Note: This script generates commands to run in Claude Code.
      Copy and paste the output into Claude Code to execute.
EOF
}

check_prerequisites() {
    local errors=0

    if [[ ! -f "$MARKETPLACES_FILE" ]]; then
        log_error "Marketplaces file not found: $MARKETPLACES_FILE"
        ((errors++))
    fi

    if [[ ! -f "$PLUGINS_FILE" ]]; then
        log_error "Plugins file not found: $PLUGINS_FILE"
        ((errors++))
    fi

    # Check for jq
    if ! command -v jq &> /dev/null; then
        log_error "jq is required but not installed"
        ((errors++))
    fi

    return $errors
}

generate_marketplace_commands() {
    log_action "Marketplace commands:"
    echo ""

    # Read marketplaces from JSON (strip CR for Windows compatibility)
    local marketplaces=$(jq -r '.marketplaces | keys[]' "$MARKETPLACES_FILE" | tr -d '\r')

    for market in $marketplaces; do
        local source=$(jq -r ".marketplaces[\"$market\"].source" "$MARKETPLACES_FILE" | tr -d '\r')

        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY-RUN] Would add marketplace: $market ($source)"
        else
            echo "/plugin marketplace add $source"
        fi
    done
    echo ""
}

generate_plugin_commands() {
    local category="$1"

    log_action "Plugin install commands ($category):"
    echo ""

    # Read plugins from specified category
    local plugins=$(jq -r ".plugins.$category.items[]? | \"\(.name)@\(.marketplace)\"" "$PLUGINS_FILE" 2>/dev/null)

    if [[ -z "$plugins" ]]; then
        log_warn "No plugins found in category: $category"
        return
    fi

    for plugin in $plugins; do
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY-RUN] Would install: $plugin"
        else
            echo "/plugin install $plugin"
        fi
    done
    echo ""
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --target)
            TARGET="$2"
            shift 2
            ;;
        *)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Main
main() {
    echo "═══════════════════════════════════════════════════════════"
    echo "  Claude Plugins Sync Script"
    echo "═══════════════════════════════════════════════════════════"
    echo ""

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warn "DRY-RUN MODE - Showing what would be synced"
        echo ""
    fi

    # Check prerequisites
    if ! check_prerequisites; then
        log_error "Prerequisites check failed"
        exit 1
    fi

    echo ""
    echo "Copy the following commands into Claude Code:"
    echo "─────────────────────────────────────────────"
    echo ""

    # Generate marketplace commands
    generate_marketplace_commands

    # Generate plugin commands based on target
    case "$TARGET" in
        all)
            generate_plugin_commands "core"
            generate_plugin_commands "accesso"
            generate_plugin_commands "productivity"
            ;;
        core)
            generate_plugin_commands "core"
            ;;
        accesso)
            generate_plugin_commands "accesso"
            ;;
        productivity)
            generate_plugin_commands "productivity"
            ;;
        *)
            log_error "Unknown target: $TARGET"
            exit 1
            ;;
    esac

    echo "─────────────────────────────────────────────"
    echo ""

    # Summary
    local marketplace_count=$(jq '.marketplaces | keys | length' "$MARKETPLACES_FILE")
    local core_count=$(jq '.plugins.core.items | length' "$PLUGINS_FILE")
    local accesso_count=$(jq '.plugins.accesso.items | length' "$PLUGINS_FILE")
    local productivity_count=$(jq '.plugins.productivity.items | length' "$PLUGINS_FILE")

    echo "Summary:"
    echo "  Marketplaces: $marketplace_count"
    echo "  Core plugins: $core_count"
    echo "  Accesso plugins: $accesso_count"
    echo "  Productivity: $productivity_count"
    echo ""
    log_info "Sync commands generated!"
}

main "$@"
