# egzo's build tools, on the stock harness image with Docker inside. `egzo project up` builds it and sets the argument.
ARG EGZO_HARNESS_DOCKER_IMAGE
FROM ${EGZO_HARNESS_DOCKER_IMAGE}

# The version in egzo's go.mod. When go.mod moves on, Go downloads the newer one by itself.
ARG GO_VERSION=1.27.5

USER root

# GitHub CLI comes from GitHub's own apt repository.
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && chmod a+r /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends build-essential gh shellcheck \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-$(dpkg --print-architecture).tar.gz" | tar -C /usr/local -xz \
 && chmod -R a+rX /usr/local/go

ENV PATH=/usr/local/go/bin:/home/agent/go/bin:${PATH}
