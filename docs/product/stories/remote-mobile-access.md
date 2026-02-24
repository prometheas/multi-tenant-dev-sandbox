# Remote Mobile Access

## Story: Control a coding session from my phone via Happy Coder

**As** a developer away from my computer,
**I want to** start and monitor AI coding sessions from my phone using the Happy Coder iOS app,
**So that** I can oversee or direct coding work remotely while the agent runs safely in the sandbox.

### Acceptance Criteria

- Happy Coder CLI (`happy`) is available inside the container
- When launched as a project user, it connects to the Happy Coder relay with E2E encryption
- The Happy Coder iOS app can connect to the relay and see the session
- I can issue commands via the iOS app that execute within the project's sandboxed context
- The agent inherits the project user's permissions — cannot escape the project boundary
- SSH server accepts key-based connections on the configured port (default 2222)

### Workflow

1. From phone: open Happy Coder iOS app
2. From host (or cron/automation): `hcdc start my-web-app --tool claude`
3. Happy Coder CLI starts in container → connects to relay
4. iOS app picks up the session → full control
5. All commands execute as `project-my-web-app` in `/projects/my-web-app`
