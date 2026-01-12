#!/bin/bash
#
# Script: sync-all.sh
# Purpose: Combined sync for skills and plugins
# Usage: ./scripts/sync-all.sh [--dry-run]
#
# This script runs both deploy-skills.sh and sync-plugins.sh
#
# PRD Reference: Skills §12.4, Plugin §11.2

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_section() { echo -e "${BLUE}══════════════════════════════════════════════════════════${NC}"; }

DRY_RUN=""
if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN="--dry-run"
    echo -e "${YELLOW}[WARN] DRY-RUN MODE${NC}"
    echo ""
fi

echo ""
log_section
echo "  SYNC ALL - Skills + Plugins"
log_section
echo ""

# Step 1: Deploy skills
log_info "Step 1: Deploying skills..."
echo ""
"$SCRIPT_DIR/deploy-skills.sh" $DRY_RUN
echo ""

# Step 2: Generate plugin sync commands
log_info "Step 2: Generating plugin sync commands..."
echo ""
"$SCRIPT_DIR/sync-plugins.sh" $DRY_RUN
echo ""

log_section
echo "  SYNC ALL COMPLETE"
log_section
echo ""
log_info "Skills deployed. Plugin commands generated above - copy to Claude Code to execute."
