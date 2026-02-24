Feature: Admin Management
  As a sandbox administrator
  I want to manage projects and their isolated environments
  So that each project has a secure, reproducible development setup

  Background:
    Given the sandbox container is built from the Dockerfile
    And a valid "projects.yaml" exists with at least two projects

  Scenario: Provision project users on container start
    When I run "docker compose up -d"
    Then the container should start successfully
    And a Unix user "project-my-web-app" with uid 2001 should exist
    And a Unix user "project-my-api" with uid 2002 should exist
    And "/projects/my-web-app" should be owned by "project-my-web-app"
    And "/projects/my-api" should be owned by "project-my-api"

  Scenario: Project directories have strict permissions
    Given the container is running with initialized projects
    Then "/projects/my-web-app" should have mode "700"
    And "/projects/my-api" should have mode "700"

  Scenario: SSH authorized keys are configured per project user
    Given the container is running with initialized projects
    And the project "my-web-app" has an ssh_pubkey configured
    Then "/home/project-my-web-app/.ssh/authorized_keys" should contain the public key
    And "/home/project-my-web-app/.ssh" should have mode "700"

  Scenario: List configured projects
    When I run "hcdc list"
    Then the output should contain "my-web-app"
    And the output should contain "uid=2001"
    And the output should contain "my-api"
    And the output should contain "uid=2002"

  Scenario: Check container status
    Given the container is running
    When I run "hcdc status"
    Then the output should contain "dev-sandbox"
    And the output should show the container is running

  Scenario: Re-initialize without data loss
    Given the container is running with initialized projects
    And project "my-web-app" has files in its directory
    When the container restarts
    Then the project files should still exist
    And the user permissions should be reapplied
