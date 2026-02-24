Feature: Project Sessions
  As a developer
  I want to work on projects in isolated, dependency-managed sessions
  So that each project has the right tools and cannot interfere with other projects

  Background:
    Given the sandbox container is running
    And projects "my-web-app" and "my-api" are initialized
    And "my-web-app" has a flake.nix declaring nodejs and bun
    And "my-web-app" has an .envrc containing "use flake"

  # ── Shell sessions ──────────────────────────────────────────

  Scenario: Open a shell session for a project
    When I run "hcdc shell my-web-app"
    Then I should be logged in as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And "whoami" should output "project-my-web-app"

  Scenario: direnv activates project dependencies on cd
    Given I have a shell session for "my-web-app"
    When I cd into "/projects/my-web-app"
    Then direnv should activate the project's nix flake
    And "which node" should resolve to a nix store path
    And "which bun" should resolve to a nix store path

  Scenario: Shell session cannot access other projects
    Given I have a shell session for "my-web-app"
    When I run "ls /projects/my-api"
    Then the command should fail with "Permission denied"
    When I run "cat /projects/my-api/package.json"
    Then the command should fail with "Permission denied"

  # ── AI coding sessions ──────────────────────────────────────

  Scenario: Start a Claude Code session via Happy Coder
    When I run "hcdc start my-web-app --tool claude"
    Then an SSH session should open as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And direnv should have activated the project dependencies
    And the "happy" command should be running

  Scenario: Start a Codex CLI session
    When I run "hcdc start my-web-app --tool codex"
    Then an SSH session should open as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And the "codex" command should be running

  Scenario: Default AI tool is used when --tool is omitted
    Given projects.yaml has settings.default_tool set to "claude"
    When I run "hcdc start my-web-app"
    Then the "happy" command should be running

  # ── Remote access (Happy Coder iOS flow) ────────────────────

  Scenario: SSH into project user directly
    When I SSH to "project-my-web-app@localhost" on port 2222
    Then I should be authenticated via public key
    And I should be logged in as "project-my-web-app"

  Scenario: Happy Coder connects to relay from container
    Given I have an SSH session as "project-my-web-app"
    When I run "happy" in "/projects/my-web-app"
    Then happy-coder should start and connect to the relay server
    And the session should be available in the Happy Coder iOS app

  # ── Isolation verification ──────────────────────────────────

  Scenario: AI agent in project A cannot modify project B
    Given Claude Code is running as "project-my-web-app"
    When the agent attempts to write to "/projects/my-api/hack.txt"
    Then the write should fail with a permission error
    And no file should be created in "/projects/my-api/"

  Scenario: AI agent can modify files in its own project
    Given Claude Code is running as "project-my-web-app"
    When the agent creates a file "/projects/my-web-app/new-feature.ts"
    Then the file should exist with owner "project-my-web-app"
