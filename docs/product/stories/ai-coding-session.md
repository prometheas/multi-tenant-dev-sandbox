# AI Coding Session

## Story: Launch an AI-assisted coding session for a project

**As** a developer,
**I want to** run a single command to start a Claude Code or Codex session inside my project's isolated environment,
**So that** I can use AI coding assistance that is sandboxed to only my project's files.

### Acceptance Criteria

- `hcdc start my-project --tool claude` opens a Happy Coder session wrapping Claude Code
- `hcdc start my-project --tool codex` opens an OpenAI Codex CLI session
- The session runs as the project-specific Unix user
- The AI tool can only read/write files in the project directory
- direnv auto-activates the project's nix flake dependencies before the tool starts
- Default tool is configurable in `projects.yaml` (`settings.default_tool`)

### Workflow

1. `hcdc start my-web-app` → SSH as `project-my-web-app`, cd to project, direnv activates, `happy` starts
2. Claude Code launches within the Happy Coder wrapper
3. AI agent can modify files in `/projects/my-web-app` only
4. Session ends when the user exits the tool
