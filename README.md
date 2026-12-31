# egzo examples

Getting started with [egzo](https://github.com/egzo-ai/egzo): install it, run a first project, and, if you want the web UI,
a hub. Clone this repository and follow an example's README: the project examples copy `.env.example` to `.env` and fill it in.
For the hub, see [the quick start](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md).

```sh
git clone https://github.com/egzo-ai/egzo-examples.git
cd egzo-examples
```

| Example | |
|---|---|
| [`projects/simple`](projects/simple) | one Claude Code agent |
| [`projects/multi-providers`](projects/multi-providers) | Claude Code, OpenCode and Codex in one project |
| [`projects/docker-in-docker`](projects/docker-in-docker) | an agent that runs Docker, with sysbox |
| [`projects/operator`](projects/operator) | an agent that manages your other projects: it writes the changes, you approve the jobs that apply them |
| [`projects/egzo-in-egzo`](projects/egzo-in-egzo) | working on egzo itself: a shared image with its build tools, a container and a Kata VM with Docker |
| [`hub/caddy-dex-github`](hub/caddy-dex-github) | a hub for a team: Caddy, Dex, sign in with GitHub |

Each example has a short README with the exact commands. The projects clone egzo's own repository, so the agents have
something to work on; each `egzo.yaml` says where to put your own.

## 1. Install egzo

Linux, amd64 or arm64, with Docker or rootless Podman. The installer checks the binary against the release's `SHA256SUMS`
and puts it in `~/.local/bin`, with no sudo:

```sh
curl -fsSL https://github.com/egzo-ai/egzo/releases/latest/download/install.sh | sh
egzo system check       # is your container engine ready?
```

To read the script first, or download the binary by hand, see
[Installation](https://github.com/egzo-ai/egzo/blob/main/docs/install.md#get-egzo). Run the installer again to upgrade.

## 2. A first project

[`projects/simple`](projects/simple): one Claude Code agent in a sandbox, signed in with your Claude subscription.

```sh
cd projects/simple
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
egzo project up
egzo agent spawn claude --attach    # sign in with /login; Ctrl-] detaches
```

For a project of your own, the hub's **New project** page writes the first files
([quick start](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md)). Without a hub, start from the file in
[Local operations](https://github.com/egzo-ai/egzo/blob/main/docs/local-operations.md).

## 3. Optional: a hub

The hub is egzo's web UI: every project and agent, terminals in the browser, previews of what agents build.

- [The quick start](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md) to try it on this machine in a few commands.
- [`hub/caddy-dex-github`](hub/caddy-dex-github) for a team.

## Upgrading

The versions are pinned in the files themselves: the image tags in each `compose.yaml`. Your settings and secrets are in
`.env`, which git ignores. To upgrade a hub:

```sh
git pull && docker compose up -d
```

Upgrade egzo itself with the installer. The examples are checked every night against its latest release.

## Everything else

The documentation is in egzo's repository: [`docs/`](https://github.com/egzo-ai/egzo/blob/main/docs/README.md), starting
with [the project file](https://github.com/egzo-ai/egzo/blob/main/docs/project-file.md),
[managing projects](https://github.com/egzo-ai/egzo/blob/main/docs/managing-projects.md) and
[the hub](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md). Questions go to egzo's
[discussions](https://github.com/egzo-ai/egzo/discussions), bugs in these examples to this repository's issues.

## License

Copyright (C) Neopeak Internet Solutions inc. These examples are licensed under the [0BSD license](LICENSE): copy them
into your own projects freely. egzo itself is AGPL-3.0-only.
