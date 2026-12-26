# egzo examples

Getting started with [egzo](https://github.com/egzo-ai/egzo): install it, run a first project, and, if you want the web UI,
a hub. Clone this repository and follow an example's README: the project examples copy `.env.example` to `.env` and fill it in;
the hub demo is a single `docker run`.

```sh
git clone https://github.com/egzo-ai/egzo-examples.git
cd egzo-examples
```

| Example | |
|---|---|
| [`projects/simple`](projects/simple) | one Claude Code agent |
| [`projects/multi-providers`](projects/multi-providers) | Claude Code, OpenCode and Codex in one project |
| [`projects/docker-in-docker`](projects/docker-in-docker) | an agent that runs Docker, with sysbox |
| [`hub/demo`](hub/demo) | the hub on this machine in one `docker run` |
| [`hub/caddy-dex-github`](hub/caddy-dex-github) | a hub for a team: Caddy, Dex, sign in with GitHub |
| [`hub/egzo-in-egzo`](hub/egzo-in-egzo) | a hub, and a project, inside one agent sandbox |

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

In a repository of your own, `egzo project wizard` asks a few questions and writes a file like it.

## 3. Optional: a hub

The hub is egzo's web UI: every project and agent, terminals in the browser, previews of what agents build.

- [`hub/demo`](hub/demo) to try it, on this machine, in one `docker run`.
- [`hub/caddy-dex-github`](hub/caddy-dex-github) for a team.

## Upgrading

The versions are pinned in the files themselves: the image tags in each `compose.yaml`, and the tag in the
[`hub/demo`](hub/demo/README.md) command. Your settings and secrets are in `.env`, which git ignores. To upgrade a hub with compose:

```sh
git pull && docker compose up -d
```

For `hub/demo`, stop the container, pull the newer `ghcr.io/egzo-ai/egzo-hub` tag and run its command again with that tag; the
database in the `egzo-hub-data` volume stays. Dependabot updates the compose files; update the demo's tag by hand with the release.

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
