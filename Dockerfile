FROM debian:bookworm-slim

# ── Layer 1: System dependencies ──────────────────────────────
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates \
       curl \
       git \
       xz-utils \
       sudo \
       openssh-server \
       locales \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd \
    && sed -i 's/^#\s*en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen \
    && locale-gen

ENV LANG=en_US.UTF-8

# ── Layer 2: Admin user (runs init, has sudo for maintenance) ─
RUN useradd -m -s /bin/bash -u 1000 admin \
    && echo "admin ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/admin \
    && chmod 0440 /etc/sudoers.d/admin

# ── Layer 3: Install Nix (multi-user daemon) ─────────────────
# Multi-user mode is required so project users can evaluate flakes
# via direnv. The nix-daemon mediates store access for all users.
RUN curl -L https://nixos.org/nix/install | sh -s -- --daemon

RUN mkdir -p /etc/nix \
    && printf '%s\n' \
       'experimental-features = nix-command flakes' \
       'sandbox = false' \
       > /etc/nix/nix.conf

ENV PATH="/nix/var/nix/profiles/default/bin:${PATH}"

# ── Layer 4: Install global Nix packages from flake ──────────
COPY flake.nix flake.lock /tmp/sandbox-flake/

ENV NIXPKGS_ALLOW_UNFREE=1
RUN cd /tmp/sandbox-flake \
    && nix profile install --impure .#packages.x86_64-linux.default \
    && rm -rf /tmp/sandbox-flake

# ── Layer 5: Install npm-based tools globally ─────────────────
RUN npm install -g happy-coder @openai/codex

# ── Layer 6: Configure direnv + nix-direnv globally ──────────
RUN mkdir -p /etc/direnv \
    && printf 'source %s/share/nix-direnv/direnvrc\n' \
       "$(dirname "$(dirname "$(readlink -f "$(which direnv)")")")" \
       > /etc/direnv/direnvrc

# ── Layer 7: SSH configuration ────────────────────────────────
USER root

RUN sed -i \
    -e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
    -e 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' \
    -e 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \
    /etc/ssh/sshd_config

# ── Layer 8: Copy scripts ────────────────────────────────────
COPY scripts/init-projects.sh /usr/local/bin/init-projects
COPY scripts/entrypoint.sh /usr/local/bin/entrypoint
RUN chmod +x /usr/local/bin/init-projects /usr/local/bin/entrypoint

# ── Projects volume mount point ──────────────────────────────
RUN mkdir -p /projects

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint"]
