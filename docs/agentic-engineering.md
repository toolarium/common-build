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
cb --install agentic-engineering 0.5.0
```

## What Gets Installed

The setup script (`agentic-setup.sh` / `agentic-setup.bat`) installs Claude Code configuration into your user home directory. Your own settings, skills and agents are kept, and every changed file is backed up first:

- **Rules** — generic working rules for every session, including the agent part of the Definition of Done
- **Permissions** — deny/ask rules (e.g. no `git commit`/`git push`, no access to credentials); the `auto` and `bypassPermissions` modes are disabled
- **Hooks** — credential and override checks, project type and organization context, organization hooks, data privacy (they need Bash; on Windows without Git Bash, everything else is installed)
- **Skills** — on-demand guideline sets that the agent loads when a task touches their topic
- **Agents** — a read-only `reviewer` subagent that checks changes; its model can be set with `--reviewer-model <model>` when running the setup script (default `inherit`)

## Project Type Context (common-gradle-build projects)

For projects built with [common-gradle-build](https://github.com/toolarium/common-gradle-build), the `project-type-context.sh` SessionStart hook reads `projectType` from `gradle.properties` and automatically adds the relevant skills to the session context. No manual configuration is needed.

```properties
# gradle.properties
projectType = java-library
```

Each project type maps to a set of skills (e.g. `toolarium-java-coding-standards`, `toolarium-dockerfile`, `toolarium-quarkus-health-checks`). See the [common-gradle-build agentic engineering documentation](https://github.com/toolarium/common-gradle-build/blob/master/docs/agentic-engineering.md) for the full skill mapping per project type.

## Organization Configuration

An [organization config](organization-config.md) can add its own agentic configuration — it can only add to the generic setup, never weaken it:

- `agentic/` — rules, Definition of Done, deny/ask permissions, skills, project-type lists and hooks of the organization
- `conf/` — the data-privacy word list (protected words are replaced by tokens before Claude sees them)

The organization is resolved **per project**, the same way the build does it: the hooks call `cb --setenv` in the project folder, so the project's git remote selects the organization config. One installation therefore serves several organizations. Only the deny/ask rules are installed, as the union of all organization configs found, because Claude Code can't switch permissions per project; re-run the setup after a change.

Several organizations can share a **general config**. An organization inherits it from its own `bin/cb-custom.sh` / `bin/cb-custom.bat`: in `customConfigUpdateEnd` / `:CUSTOM_CONFIG_UPDATE_END` (lifecycle hook `custom-config-update-end`) it calls `agentic-parent-update` of the installed package, which fetches the general config into `parent/` of the local organization config copy:

```bash
customConfigUpdateEnd() {
	agenticBin="$CB_HOME/current/agentic-engineering/bin"
	[ -f "$agenticBin/agentic-parent-update.sh" ] && bash "$agenticBin/agentic-parent-update.sh" "https://git.example.com/group/general-config.git"
	[ -f "$agenticBin/agentic-setup.sh" ] && bash "$agenticBin/agentic-setup.sh"
	return 0
}
```

The setup call is optional; it applies changed deny/ask rules right away. A new `organization-config` project of [common-gradle-build](https://github.com/toolarium/common-gradle-build) gets samples of all files. For details see the [organization layer](https://github.com/toolarium/toolarium-agentic-engineering/blob/main/docs/organization-layer.md) and [data privacy](https://github.com/toolarium/toolarium-agentic-engineering#data-privacy) documentation.

## Project Configuration File

Adding a `.toolarium-agentic-engineering` file to a project root enables project-level configuration. An empty file keeps all hooks active and signals that the project participates in toolarium-agentic-engineering support. Set `hooks = off` (together with a matching entry in the Overrides table of `AGENTS.md`) to disable all toolarium hooks for that project. Only a human may change the file.

## See Also

- [toolarium-agentic-engineering](https://github.com/toolarium/toolarium-agentic-engineering) — the upstream project
- [Organization layer](https://github.com/toolarium/toolarium-agentic-engineering/blob/main/docs/organization-layer.md) — organization and general config in detail
- [common-gradle-build agentic engineering docs](https://github.com/toolarium/common-gradle-build/blob/master/docs/agentic-engineering.md) — project-type skill mapping, organization config samples
- [common-build](https://github.com/toolarium/common-build) — back to main documentation
