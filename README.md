# Design Skills & Plugins Collection

A curated collection of Claude Code design skills and plugins for UI/UX design, visual QA, and creative workflows.

## Structure

```
skills/          # Custom Claude Code skills
plugins/         # Third-party plugin skills
```

## Skills

### Design & Review
| Skill | Description |
|-------|-------------|
| `design-review` | Designer's eye QA - visual inconsistency, spacing, hierarchy |
| `plan-design-review` | Design dimension rating (0-10) with interactive review |
| `plan-ceo-review` | CEO/founder-mode plan review (10-star product thinking) |
| `plan-eng-review` | Engineering manager-mode plan review |

### UI Building & Cloning
| Skill | Description |
|-------|-------------|
| `aidesigner-frontend` | AIDesigner-powered frontend/LP/dashboard creation |
| `clone-website` | Pixel-perfect website cloning (Next.js + shadcn/ui + Tailwind v4) |
| `frontend-patterns` | React/Next.js frontend patterns and best practices |

### Visual QA & Browser Automation
| Skill | Description |
|-------|-------------|
| `browse` | Headless browser for QA testing and site dogfooding |
| `browser-use` | Browser automation via browser-use CLI |
| `gstack` | Fast headless browser for QA and interaction testing |
| `verify-ui` | browser-use CLI based UI verification and screenshot checks |
| `qa` | Systematic QA testing with auto-fix |
| `qa-only` | Report-only QA testing with health scores |
| `overnight` | 11-phase autonomous full-stack QA engine |

### Creative & Content
| Skill | Description |
|-------|-------------|
| `content-engine` | Multi-platform content systems (X, LinkedIn, TikTok, YouTube) |
| `prompt-master` | Optimized prompts for any AI tool (LLM, Midjourney, etc.) |
| `prompt-optimizer` | ECC-enriched prompt analysis and optimization |

### Workflow & Orchestration
| Skill | Description |
|-------|-------------|
| `team-builder` | Interactive agent picker for parallel design teams |
| `autoresearch` | Autonomous skill prompt optimizer with scoring |
| `blueprint` | Multi-session construction plan with dependency DAGs |
| `strategic-compact` | Context compaction timing for long sessions |

## Plugins

### Anthropic Agent Skills
- `algorithmic-art` - Algorithmic art generation
- `brand-guidelines` - Brand guideline creation
- `canvas-design` - Canvas design
- `frontend-design` - Frontend design
- `theme-factory` - Theme generation
- `web-artifacts-builder` - Web artifact builder
- `slack-gif-creator` - Slack GIF creation

### Third-Party
- `claude-plugins-official-frontend-design` - Official frontend design plugin
- `ui-ux-pro-max-skill` - UI/UX Pro Max (v2.0.1)
- `visual-documentation-plugin` - Architecture diagrams, dashboards, flowcharts, timelines

## Installation

Copy skills to your Claude Code skills directory:

```bash
cp -r skills/* ~/.claude/skills/
```

Copy plugins to your Claude Code plugins directory:

```bash
cp -r plugins/* ~/.claude/plugins/marketplaces/
```
