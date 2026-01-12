# claude-config

Cross-platform configuration repository for Claude Code skills and plugins.

## Purpose

This repository provides centralized management of:
- **Skills**: Development-time knowledge files for Claude Code
- **Plugins**: Marketplace and plugin synchronization
- **Scripts**: Deployment and validation automation

## Structure

```
claude-config/
├── marketplaces/
│   └── known_marketplaces.json    # Marketplace registry
├── plugins/
│   └── desired_plugins.json       # Target plugin set
├── skills/
│   ├── public/                    # Symlink to labs/claude-skills
│   └── internal/                  # Symlink to work/claude-skills-internal
├── scripts/
│   ├── deploy-skills.sh           # Deploy skills to environments
│   ├── sync-plugins.sh            # Sync plugins across platforms
│   ├── sync-all.sh                # Full environment sync
│   └── validate-all.sh            # Validation checks
└── README.md
```

## Quick Start

```bash
# Deploy skills to all environments
./scripts/deploy-skills.sh

# Preview changes without applying
./scripts/deploy-skills.sh --dry-run

# Sync plugins
./scripts/sync-plugins.sh

# Full validation
./scripts/validate-all.sh
```

## Environments

| Environment | Skills Location | Plugins Location |
|-------------|-----------------|------------------|
| Windows | `~/.claude/skills/` | `~/.claude/plugins/` |
| WSL | `~/.claude/skills/` | `~/.claude/plugins/` |

## Related PRDs

- `PRD-Skills-Refactoring-2025-01-12.md` - Skills refactoring initiative
- `PRD-Plugin-Unified-Strategy-2025-01-12.md` - Plugin ecosystem strategy

## Version

Created: 2026-01-12
PRD Reference: Skills §12.2, Plugin §11.1
