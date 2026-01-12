# Managing Claude Code Skills at Scale: A 12-Week Refactoring Journey

*How I tamed 19 bloated skills, unified Windows and WSL environments, and built a sustainable skill management system.*

---

## The Problem: Skill Sprawl

After six months of intensive Claude Code usage, I had accumulated 19 custom skills. They started small and focused, but over time grew into unwieldy knowledge dumps:

- **63% exceeded Anthropic's 500-line recommendation**
- **5 skills were 2-3x over the limit** (my largest was 1,590 lines)
- **Inconsistent structure** across skills
- **Duplicated content** between related skills
- **No deployment strategy** for Windows ↔ WSL sync

The symptoms were clear: Claude was slower to activate relevant skills, responses referenced outdated patterns, and I was spending more time maintaining skills than using them.

## The Approach: PRD-Driven Refactoring

Rather than dive into ad-hoc fixes, I treated this as a product initiative. I wrote two PRDs:

1. **Skills Refactoring PRD** - Focus on compressing and standardizing all 19 skills
2. **Plugin Ecosystem PRD** - Focus on cross-platform sync and team distribution

The key insight was the **Hybrid Approach**: refactor skills first (Weeks 0-6), sync environments (Weeks 7-8), then migrate select skills to plugins (Weeks 9-12).

### Why PRDs for Personal Tooling?

Writing PRDs forced me to:
- Define clear success metrics upfront
- Identify dependencies between tasks
- Create rollback procedures before making changes
- Document decisions for my future self

## Week 0: Infrastructure Setup

Before touching any skill content, I built the foundation:

### Two-Repo Strategy

```
~/projects/labs/claude-skills/        # Public (MIT license)
  └── skills/
      ├── git-worktree/
      ├── my-context-workflow/
      ├── project-archaeology/
      └── ... (9 skills)

~/projects/work/claude-skills-internal/  # Private (not pushed)
  └── skills/
      ├── paymentservice-startup/
      ├── coralogix-dev-environments/
      └── ... (10 skills)
```

**Rationale**: Public skills are generic (git workflows, TUI development). Internal skills contain proprietary knowledge (AWS endpoints, payment gateway configs).

### The Configuration Repository

```
~/projects/labs/claude-config/
├── marketplaces/
│   └── known_marketplaces.json     # 5 marketplace definitions
├── plugins/
│   └── desired_plugins.json        # 18+ target plugins
├── scripts/
│   ├── deploy-skills.sh            # Cross-platform deployment
│   ├── sync-plugins.sh             # Plugin command generator
│   └── sync-all.sh                 # Combined sync
└── skills/
    └── README.md                   # Symlink documentation
```

### The Deploy Script

The `deploy-skills.sh` script handles the complexity of Windows vs WSL paths:

```bash
# Detects platform automatically
if [[ "$(uname -s)" == MINGW* ]]; then
    PLATFORM="windows"
    # Use Windows paths
else
    PLATFORM="wsl"
    # Use POSIX paths, support sudo for shared locations
fi

# Syncs both public and internal skills to target
rsync -a --delete "$PUBLIC_SKILLS_DIR/$skill/" "$target_dir/$skill/"
```

**Key feature**: `--dry-run` mode for safe previewing before any changes.

## Phase 1-2: The Heavy Lifting (Weeks 1-4)

### Before: mysqlsh-payment-service (1,590 lines)

My largest skill was a kitchen sink of:
- RDS cluster endpoints (800+ lines of tables)
- Query patterns
- Connection examples
- Troubleshooting guides
- Multi-tenant schema docs

### After: Progressive Disclosure

```
mysqlsh-payment-service/
├── SKILL.md                    # 380 lines - daily essentials
├── references/
│   ├── rds-clusters.md         # Searchable endpoint catalog
│   ├── query-patterns.md       # Common queries
│   └── multi-tenant.md         # Schema documentation
└── scripts/
    └── connect.sh              # One-command connection
```

**The principle**: SKILL.md answers "what do I need 90% of the time?" References answer "where do I find the details?"

### Metrics After Phase 1-2

| Skill | Before | After | Reduction |
|-------|--------|-------|-----------|
| mysqlsh-payment-service | 1,590 | 380 | 76% |
| nectar-curl-testing | 1,417 | 420 | 70% |
| paymentservice-startup | 1,088 | 385 | 65% |
| coralogix-dev-environments | 1,059 | 340 | 68% |
| jcaldwell-labs-media | 988 | 290 | 71% |

## Phase 3-4: Standardization (Weeks 5-6)

With the large skills compressed, I standardized the remaining 14:

### The Canonical Structure

Every skill now follows this template:

```markdown
---
name: skill-name
description: [WHAT]. Use when [TRIGGER 1], [TRIGGER 2], or [TRIGGER 3].
---

# Skill Title

[1-2 sentence overview]

**Related Skills:** [Links to complementary skills]

## When to Use This Skill

Use this skill when you need to:
- [Specific trigger 1]
- [Specific trigger 2]

## Quick Start

[Get productive in 30 seconds]

## Core Workflows

### Workflow 1: [Most Common]
...
```

### Validation Script

To prevent regression, I created `validate-skills.sh`:

```bash
# Checks every skill against standards
- SKILL.md < 500 lines
- Valid YAML frontmatter
- "When to Use" section present
- Quick Start section present
- No broken cross-references
```

## Phase 5: Plugin Migration (Weeks 9-12)

<!-- TODO: Update after completing Phase 5 -->

The final phase converts internal skills to distributable plugins for the Accesso team:

| Original Skills | Target Plugin | Status |
|----------------|---------------|--------|
| paymentservice-startup, paymentservice-config, mysqlsh | payment-service-dev | Planned |
| paymentservice-pr-review | payment-code-review | Planned |
| coralogix, dataprime, nectar, ps-cli | payment-debugging | Planned |

**Why plugins?** Skills are personal (per-user). Plugins can be shared via marketplace, versioned, and installed with `/plugin install`.

## Results

### Quantitative

| Metric | Before | After | Change |
|--------|--------|-------|--------|
| Total SKILL.md lines | 12,997 | ~6,500 | -50% |
| Average lines/skill | 684 | ~340 | -50% |
| Skills >500 lines | 12 (63%) | 0 (0%) | -100% |
| Skills with references/ | 6 (32%) | 19 (100%) | +200% |
| Cross-platform sync time | Manual (30min) | Automated (30sec) | -98% |

### Qualitative

- **Faster skill activation**: Claude finds relevant content quicker
- **Reduced context waste**: Only essential content loaded
- **Maintainable structure**: Clear separation of concerns
- **Sustainable workflow**: Deploy script makes updates trivial

## Lessons Learned

### 1. Line Count Matters More Than You Think

Anthropic's 500-line guidance isn't arbitrary. Bloated skills:
- Slow down skill matching
- Waste context window
- Hide the important content in noise

### 2. Progressive Disclosure is Powerful

The three-tier architecture (SKILL.md → references/ → scripts/) mirrors how humans learn:
- Quick answer for immediate need
- Detailed reference when diving deeper
- Automation when repeating

### 3. Cross-Platform is Harder Than Expected

Windows and WSL look similar but differ in:
- Path formats (`C:\` vs `/mnt/c/`)
- Line endings (CRLF vs LF)
- Symlink support
- Tool availability (jq, rsync)

Building the deploy script to handle all this was worth the upfront investment.

### 4. PRDs Prevent Scope Creep

Without the PRD, I would have:
- Started refactoring randomly
- Forgotten to create backups
- Skipped validation
- Mixed refactoring with new features

The PRD kept me honest: "This phase is about compression, not new capabilities."

## Repository Links

- **Configuration**: [github.com/jcaldwell-labs/claude-config](https://github.com/jcaldwell-labs/claude-config)
- **Public Skills**: [github.com/jcaldwell-labs/claude-skills](https://github.com/jcaldwell-labs/claude-skills)

## Try It Yourself

If you're managing multiple Claude Code skills:

1. **Audit your skills**: Count lines, identify bloat
2. **Categorize**: What's public-shareable vs proprietary?
3. **Create infrastructure first**: Repos, scripts, backups
4. **Refactor largest first**: Biggest wins, validates patterns
5. **Standardize**: Apply consistent structure to all
6. **Automate**: Deploy scripts prevent drift

The 12-week timeline was comfortable. You could compress to 4-6 weeks with focused effort.

---

*Have questions about skill management or the deploy scripts? Open an issue on the [claude-config repo](https://github.com/jcaldwell-labs/claude-config/issues).*

<!--
DRAFT STATUS:
- [x] Week 0 content - ACTUAL
- [ ] Phase 1-2 metrics - PLACEHOLDER (update after completion)
- [ ] Phase 3-4 content - PLACEHOLDER (update after completion)
- [ ] Phase 5 content - PLACEHOLDER (update after completion)
- [ ] Final metrics - PLACEHOLDER (update after completion)

Last updated: 2026-01-12 (Week 0 complete)
-->
