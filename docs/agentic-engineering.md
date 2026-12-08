# Agentic Engineering Support

> Works with [**toolarium-agentic-engineering**](https://github.com/toolarium/toolarium-agentic-engineering) — install and configure [Claude Code](https://docs.anthropic.com/en/docs/claude-code/overview) user settings for the toolarium ecosystem with a single command.

## Overview

The `agentic-engineering` package integrates common-build with the [toolarium-agentic-engineering](https://github.com/toolarium/toolarium-agentic-engineering) project. It downloads the release archive and runs the setup script to install or update Claude Code configuration in your home directory (`~/.claude` on Linux/macOS, `%USERPROFILE%\.claude` on Windows).

## Installation

```bash
cb --install agentic-engineering
```

To install a specific version:

```bash
cb --install agentic-engineering 0.4.0
```

## What Gets Installed

The setup script (`agentic-setup.sh` / `agentic-setup.bat`) installs Claude Code configuration into your user home directory:

- **Rules** — project-specific instructions and conventions for toolarium repositories
- **Permissions** — allowed tools and operations for agentic workflows
- **Hooks** — lifecycle hooks that enhance Claude Code's behavior in toolarium projects
- **Skills** — on-demand guideline sets that the agent loads when a task touches their topic

## Project Type Context (common-gradle-build projects)

For projects built with [common-gradle-build](https://github.com/toolarium/common-gradle-build), the `project-type-context.sh` SessionStart hook reads `projectType` from `gradle.properties` and automatically adds the relevant skills to the session context. No manual configuration is needed.

```properties
# gradle.properties
projectType = java-library
```

Each project type maps to a set of skills (e.g. `toolarium-java-coding-standards`, `toolarium-dockerfile`, `toolarium-quarkus-health-checks`). See the [common-gradle-build agentic engineering documentation](https://github.com/toolarium/common-gradle-build/blob/master/docs/agentic-engineering.md) for the full skill mapping per project type.

## Project Configuration File

Adding a `.toolarium-agentic-engineering` file to a project root enables project-level configuration. An empty file keeps all hooks active and signals that the project participates in toolarium-agentic-engineering support. Set `hooks = off` (with a matching Overrides entry in `AGENTS.md`) to disable the SessionStart hook for that project.

## See Also

- [toolarium-agentic-engineering](https://github.com/toolarium/toolarium-agentic-engineering) — the upstream project
- [common-gradle-build agentic engineering docs](https://github.com/toolarium/common-gradle-build/blob/master/docs/agentic-engineering.md) — project-type skill mapping
- [common-build](https://github.com/toolarium/common-build) — back to main documentation
