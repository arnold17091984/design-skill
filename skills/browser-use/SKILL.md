---
name: browser-use
version: 1.0.0
description: |
  Browser automation via browser-use CLI. Open pages, click elements, fill forms,
  take screenshots, extract data, and run E2E workflows — all from the terminal.
  ~50ms per command with daemon architecture. Supports headless, real Chrome profiles,
  and cloud browsers. Use when asked to "browse", "open URL", "test the site",
  "fill the form", "screenshot", "scrape", or "check the page".
allowed-tools:
  - Bash
  - Read
  - Write
  - AskUserQuestion

---

# Browser Use CLI Skill

## Environment Setup

Before any browser-use command, ensure the virtualenv is activated:

```bash
source /Users/maemuraeisuke/.browser-use-env/bin/activate
```

**IMPORTANT**: Always prefix commands with activation, or use the full path:
```bash
source /Users/maemuraeisuke/.browser-use-env/bin/activate && browser-use <command>
```

## Quick Reference

### Navigation
```bash
browser-use open <url>                    # Open URL
browser-use back                          # Go back
browser-use scroll down --amount 500      # Scroll down
browser-use scroll up --amount 500        # Scroll up
```

### Inspect Page
```bash
browser-use state                         # Get page state (URL, title, numbered elements)
browser-use screenshot                    # Screenshot to stdout (base64)
browser-use screenshot /tmp/page.png      # Screenshot to file
browser-use get html                      # Get page HTML
browser-use get text                      # Get page text
browser-use get url                       # Get current URL
```

### Interact
```bash
browser-use click <index>                 # Click element by index (from `state`)
browser-use click <x> <y>                 # Click by coordinates
browser-use input <index> "text"          # Type into element
browser-use type "text"                   # Type text (no target)
browser-use select <index> "value"        # Select dropdown option
browser-use upload <index> /path/file     # Upload file
browser-use hover <index>                 # Hover over element
browser-use dblclick <index>              # Double-click
browser-use keys "Enter"                  # Send keyboard key
```

### Wait
```bash
browser-use wait selector "css-selector"  # Wait for element
browser-use wait text "Success"           # Wait for text
browser-use wait url "contains-this"      # Wait for URL change
```

### Tabs & Cookies
```bash
browser-use switch <tab-number>           # Switch tab
browser-use close-tab                     # Close current tab
browser-use cookies get                   # Get all cookies
browser-use cookies set '{"name":"x","value":"y","domain":".example.com"}'
browser-use cookies export /tmp/cookies.json
browser-use cookies import /tmp/cookies.json
```

### Data Extraction
```bash
browser-use extract "What products are listed?"  # LLM-powered extraction
browser-use eval "document.title"                # Execute JavaScript
```

### Session Management
```bash
browser-use sessions                      # List active sessions
browser-use close                         # Close browser & daemon
browser-use --session myname open <url>   # Named session (parallel)
```

## Browser Modes

### 1. Headless (default)
```bash
browser-use open https://example.com
```

### 2. Headed (visible window)
```bash
browser-use --headed open https://example.com
```

### 3. Real Chrome Profile (use existing logins)
```bash
browser-use --profile open https://example.com           # Default profile
browser-use --profile "Profile 1" open https://example.com  # Named profile
```

### 4. Connect to Running Chrome
```bash
browser-use --connect open https://example.com
```

## Workflow Patterns

### QA Testing
```bash
# 1. Open the page
browser-use open https://myapp.com/login

# 2. Get element indices
browser-use state

# 3. Fill form
browser-use input 0 "user@example.com"
browser-use input 1 "password123"
browser-use click 2

# 4. Verify result
browser-use wait text "Dashboard"
browser-use screenshot /tmp/after-login.png
```

### Data Scraping
```bash
# 1. Navigate
browser-use open https://target-site.com

# 2. Extract with JS
browser-use eval "JSON.stringify(Array.from(document.querySelectorAll('.item')).map(e => ({title: e.querySelector('h2')?.textContent, price: e.querySelector('.price')?.textContent})))"

# 3. Or use LLM extraction
browser-use extract "List all product names and prices on this page as JSON"
```

### Multi-Page Workflow
```bash
browser-use open https://app.com/page1
browser-use screenshot /tmp/step1.png
browser-use click 5
browser-use wait url "/page2"
browser-use screenshot /tmp/step2.png
browser-use state
```

## Tips

- Always run `browser-use state` first to see numbered elements before clicking/typing
- Use `--json` flag for machine-readable output
- Use named sessions (`--session`) for parallel browser workflows
- Use `--profile` to leverage existing Chrome logins (no need to re-authenticate)
- Close sessions when done to free resources: `browser-use close`
- Screenshots saved as PNG; read them with the Read tool to view
- The daemon persists between commands — no startup penalty after first command
