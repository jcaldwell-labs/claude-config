#!/bin/bash
#
# Script: deploy-skills.sh
# Purpose: Deploy skills from canonical sources to all target environments
# Usage: ./scripts/deploy-skills.sh [--dry-run] [--target TARGET]
#
# Prerequisites:
#   - Public skills repo at ~/projects/labs/claude-skills
#   - Internal skills at ~/projects/work/claude-skills-internal
#
# Targets:
#   all      - Deploy to all targets (default)
#   windows  - Windows user only
#   wsl      - Current WSL user only
#   shared   - WSL shared location only (/usr/local/share)
#
# Examples:
#   ./scripts/deploy-skills.sh                    # Deploy everywhere
#   ./scripts/deploy-skills.sh --dry-run          # Preview changes
#   ./scripts/deploy-skills.sh --target windows   # Windows only
#
# PRD Reference: Skills PRD Section 11.4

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

# Detect platform and set paths accordingly
if [[ "$(uname -s)" == MINGW* ]] || [[ "$(uname -s)" == MSYS* ]]; then
    # Running on Windows (git-bash/MSYS)
    PLATFORM="windows"
    PUBLIC_SKILLS_DIR="$HOME/projects/labs/claude-skills/skills"
    INTERNAL_SKILLS_DIR="$HOME/projects/work/claude-skills-internal/skills"
    WINDOWS_TARGET="$HOME/.claude/skills"
    WSL_USER_TARGET=""  # Not accessible from Windows
    WSL_SHARED_TARGET="" # Not accessible from Windows
else
    # Running on Linux/WSL
    PLATFORM="wsl"
    PUBLIC_SKILLS_DIR="$HOME/projects/labs/claude-skills/skills"
    INTERNAL_SKILLS_DIR="$HOME/projects/work/claude-skills-internal/skills"
    WINDOWS_TARGET="/mnt/c/Users/JefferyCaldwell/.claude/skills"
    WSL_USER_TARGET="$HOME/.claude/skills"
    WSL_SHARED_TARGET="/usr/local/share/claude-skills"
fi

# Options
DRY_RUN=false
TARGET="all"
VERBOSE=false

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
log_action() { echo -e "${BLUE}[ACTION]${NC} $1"; }

show_help() {
    cat << EOF
Usage: ./scripts/deploy-skills.sh [OPTIONS]

Deploy skills from canonical sources to target environments.

Options:
  -h, --help      Show this help message
  --dry-run       Preview changes without applying
  --verbose, -v   Show detailed output
  --target TARGET Deploy to specific target (all, windows, wsl, shared)

Current configuration:
  Platform:        $PLATFORM
  Public skills:   $PUBLIC_SKILLS_DIR
  Internal skills: $INTERNAL_SKILLS_DIR
  Windows target:  ${WINDOWS_TARGET:-"(not available)"}
  WSL user target: ${WSL_USER_TARGET:-"(not available)"}
  WSL shared:      ${WSL_SHARED_TARGET:-"(not available)"}
EOF
}

validate_sources() {
    local errors=0

    if [[ ! -d "$PUBLIC_SKILLS_DIR" ]]; then
        log_warn "Public skills directory not found: $PUBLIC_SKILLS_DIR"
        log_warn "Create it with: mkdir -p $PUBLIC_SKILLS_DIR"
    else
        local public_count=$(ls -1 "$PUBLIC_SKILLS_DIR" 2>/dev/null | wc -l)
        log_info "Public skills: $public_count found"
    fi

    if [[ ! -d "$INTERNAL_SKILLS_DIR" ]]; then
        log_warn "Internal skills directory not found: $INTERNAL_SKILLS_DIR"
        log_warn "Only public skills will be deployed"
    else
        local internal_count=$(ls -1 "$INTERNAL_SKILLS_DIR" 2>/dev/null | wc -l)
        log_info "Internal skills: $internal_count found"
    fi

    return $errors
}

deploy_to_target() {
    local target_dir="$1"
    local target_name="$2"
    local needs_sudo="${3:-false}"

    # Skip if target is empty (not available on this platform)
    if [[ -z "$target_dir" ]]; then
        log_warn "Target $target_name not available on $PLATFORM platform"
        return 0
    fi

    log_action "Deploying to $target_name: $target_dir"

    # Check if target is accessible
    if [[ "$needs_sudo" == "true" ]]; then
        if ! sudo test -d "$(dirname "$target_dir")" 2>/dev/null; then
            log_warn "Cannot access $target_dir (sudo required), skipping"
            return 0
        fi
    else
        local parent_dir="$(dirname "$target_dir")"
        if [[ ! -d "$parent_dir" ]]; then
            log_warn "Parent directory doesn't exist: $parent_dir"
            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "[DRY-RUN] Would create: $parent_dir"
            else
                mkdir -p "$parent_dir"
            fi
        fi
    fi

    # Create target if needed
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY-RUN] Would create: $target_dir"
    else
        if [[ "$needs_sudo" == "true" ]]; then
            sudo mkdir -p "$target_dir"
        else
            mkdir -p "$target_dir"
        fi
    fi

    # Deploy public skills
    if [[ -d "$PUBLIC_SKILLS_DIR" ]]; then
        local public_skills=$(ls -1 "$PUBLIC_SKILLS_DIR" 2>/dev/null)
        for skill in $public_skills; do
            if [[ -d "$PUBLIC_SKILLS_DIR/$skill" ]]; then
                if [[ "$DRY_RUN" == "true" ]]; then
                    log_info "[DRY-RUN] Would sync: $skill (public)"
                else
                    if [[ "$needs_sudo" == "true" ]]; then
                        sudo rsync -a --delete "$PUBLIC_SKILLS_DIR/$skill/" "$target_dir/$skill/"
                    else
                        rsync -a --delete "$PUBLIC_SKILLS_DIR/$skill/" "$target_dir/$skill/"
                    fi
                    [[ "$VERBOSE" == "true" ]] && log_info "  Synced: $skill"
                fi
            fi
        done
    fi

    # Deploy internal skills
    if [[ -d "$INTERNAL_SKILLS_DIR" ]]; then
        local internal_skills=$(ls -1 "$INTERNAL_SKILLS_DIR" 2>/dev/null)
        for skill in $internal_skills; do
            if [[ -d "$INTERNAL_SKILLS_DIR/$skill" ]]; then
                if [[ "$DRY_RUN" == "true" ]]; then
                    log_info "[DRY-RUN] Would sync: $skill (internal)"
                else
                    if [[ "$needs_sudo" == "true" ]]; then
                        sudo rsync -a --delete "$INTERNAL_SKILLS_DIR/$skill/" "$target_dir/$skill/"
                    else
                        rsync -a --delete "$INTERNAL_SKILLS_DIR/$skill/" "$target_dir/$skill/"
                    fi
                    [[ "$VERBOSE" == "true" ]] && log_info "  Synced: $skill"
                fi
            fi
        done
    fi

    log_info "Completed: $target_name"
}

count_skills() {
    local dir="$1"
    if [[ -n "$dir" ]] && [[ -d "$dir" ]]; then
        ls -1 "$dir" 2>/dev/null | wc -l
    else
        echo "N/A"
    fi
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
        --verbose|-v)
            VERBOSE=true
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
    echo "  Claude Skills Deploy Script"
    echo "  Platform: $PLATFORM"
    echo "═══════════════════════════════════════════════════════════"
    echo ""

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warn "DRY-RUN MODE - No changes will be made"
        echo ""
    fi

    # Validate sources
    validate_sources
    echo ""

    # Deploy based on target
    case "$TARGET" in
        all)
            if [[ "$PLATFORM" == "windows" ]]; then
                deploy_to_target "$WINDOWS_TARGET" "Windows (~/.claude/skills)"
            else
                deploy_to_target "$WSL_USER_TARGET" "WSL User (~/.claude/skills)"
                deploy_to_target "$WINDOWS_TARGET" "Windows"
                deploy_to_target "$WSL_SHARED_TARGET" "WSL Shared" "true"
            fi
            ;;
        windows)
            deploy_to_target "$WINDOWS_TARGET" "Windows"
            ;;
        wsl)
            deploy_to_target "$WSL_USER_TARGET" "WSL User"
            ;;
        shared)
            deploy_to_target "$WSL_SHARED_TARGET" "WSL Shared" "true"
            ;;
        *)
            log_error "Unknown target: $TARGET"
            exit 1
            ;;
    esac

    echo ""
    echo "═══════════════════════════════════════════════════════════"
    echo "  Deployment Summary"
    echo "═══════════════════════════════════════════════════════════"

    if [[ "$PLATFORM" == "windows" ]]; then
        echo "  Windows:    $(count_skills "$WINDOWS_TARGET") skills"
    else
        if [[ "$TARGET" == "all" || "$TARGET" == "wsl" ]]; then
            echo "  WSL User:   $(count_skills "$WSL_USER_TARGET") skills"
        fi
        if [[ "$TARGET" == "all" || "$TARGET" == "windows" ]]; then
            echo "  Windows:    $(count_skills "$WINDOWS_TARGET") skills"
        fi
        if [[ "$TARGET" == "all" || "$TARGET" == "shared" ]]; then
            echo "  WSL Shared: $(count_skills "$WSL_SHARED_TARGET") skills"
        fi
    fi

    echo ""
    log_info "Deploy complete!"
}

main "$@"
