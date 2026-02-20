FROM mcr.microsoft.com/devcontainers/base:ubuntu

# =============================================================================
# CUSTOMIZE: Install project-specific system dependencies below.
# Prefer devcontainer features (in devcontainer.json) for common tools
# like Node.js, Python, Go, etc.
# =============================================================================

RUN apt-get update && apt-get install -y postgresql-client && rm -rf /var/lib/apt/lists/*

USER vscode
RUN curl -fsSL https://bun.sh/install | bash
ENV PATH="/home/vscode/.bun/bin:${PATH}"
