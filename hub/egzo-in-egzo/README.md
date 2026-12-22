# egzo inside an agent sandbox

The egzo hub, and a project linked to it, running **inside one egzo agent**. It is [`hub/demo`](../demo) on a machine
that is itself a sandbox: useful to try the hub without a second machine, or to give an agent its own hub to
experiment with.

What you get, on the sandbox's `:8080`:

- a hub, with `admin` and a password you know;
- a demo project, `demo`, linked to it by a real `egzo project register`;
- two templates whose agents are a stand-in TUI: no model, no credential, no network, so nothing costs a model call.
  `coder` answers a line or two and reports `working`/`idle` to egzo, so the hub's status feed and agent pill move;
  `shell` is a small shell;
- a directory workspace `notes`, with two files, for the Files page.

## What the sandbox needs

**Docker inside the agent.** The daemon runs in the agent's own container, which takes an engine whose runtime is sysbox
or Kata. The recipe — `drop_capabilities: false`, the capabilities and security options the daemon needs, a home disk for
its storage — is [Docker inside an agent](https://github.com/egzo-ai/egzo/blob/main/docs/images.md#docker-inside-an-agent),
and egzo's `-docker` harness images have the daemon and `sudo`.

The agent also needs `egzo` on its `PATH` (the harness images have it) and a port it may serve, `web: 8080/http`, so
people can reach the hub.

## Quick start

From inside the agent, in this directory:

```sh
cp .env.example .env        # set EGZO_ADMIN_PASSWORD
./setup.sh
```

It prints the two addresses. Open `http://localhost:8080` from a shell of the sandbox, or expose the port and open it in
your browser: the agent asks egzo to `expose` its `web` port, and the address it gets works for anyone signed in to the
hub that runs the sandbox.

Then look around: **Agents** has the two templates and a **Spawn agent** dialog; an agent's page has **Attach** /
**Go to terminal**, and the terminal opens in the sidebar and stays while you browse; **Files** shows `notes`;
**Graph**, **Network**, **Members** and **Advanced** are there too. In the `coder` terminal, type `help`, `count`, or
`what time is it`.

**Rich UI** is off for these agents: it needs AHP, which only the OpenCode and Claude Code harnesses have, and those need
a model credential and the internet, which this demo deliberately avoids.

## The two addresses

- **`http://localhost:8080`** is what people use, in the sandbox itself or through the exposed port.
- **`http://172.17.0.1:8080`** is what the project names in `hub:`: its link runs in a container, where `localhost` is
  the link itself, and `172.17.0.1` is the sandbox's Docker bridge gateway. On rootless Podman, or a sandbox whose
  gateway differs, pass `LINK_URL=...` to `setup.sh` and name the same address in the project file.

## If the agent reaches the world through a proxy

`egzo project up` hands the project's link the CLI's `HTTPS_PROXY`, and a proxy cannot reach the sandbox's own gateway,
where the hub answers. `setup.sh` runs `up` and `register` with the proxy variables unset for that reason. The Docker
client's own `proxies.default` in `~/.docker/config.json` is left alone, so `docker run` in the agent keeps using the
proxy.

### A project whose agents need the internet

The demo project reaches nothing: its agents are stand-ins with no model. A project inside the sandbox whose agents need
the internet (Claude Code, OpenCode) needs its proxy sidecar to reach the outside through the sandbox's proxy. `egzo
project up` gives the proxy sidecar the HTTP proxy named in `EGZO_UPSTREAM_PROXY`; set it to the sandbox's `HTTPS_PROXY`
with the proxy's address instead of its name, because the project's containers cannot resolve the sandbox's `proxy` name:

```sh
OUTER=${HTTPS_PROXY:?the sandbox's proxy}
OUTER_HOST=${OUTER#*://}; OUTER_HOST=${OUTER_HOST##*@}; OUTER_HOST=${OUTER_HOST%%:*}
OUTER_IP=$(getent ahostsv4 "$OUTER_HOST" | awk 'NR==1 {print $1}')
export EGZO_UPSTREAM_PROXY=$(printf '%s\n' "$OUTER" | sed "s|//$OUTER_HOST:|//$OUTER_IP:|")
export EGZO_UPSTREAM_RESOLVES=1     # the sandbox has no DNS: the outer egzo proxy resolves and enforces policy
./setup.sh
```

For your own project in the same sandbox, run `egzo project up` with both variables set, and trust the certificates the
outer proxy uses for the TLS it terminates by naming the sandbox's CA bundle in the project's `egzo.yaml`:

```yaml
proxy:
  upstream:
    ca: /etc/egzo/ca/ca-bundle.crt
```

`setup.sh` only unsets the proxy variables for the hub's link and registration, so both variables reach the project's
proxy sidecar. `EGZO_UPSTREAM_RESOLVES=1` (unset or `0` disables it) is only for an upstream that is itself an egzo proxy like this
sandbox's: the
inner proxy still checks egress profiles and host names, refuses a locally private answer, and only when local DNS has no
answer (the sandbox has none) lets the outer proxy resolve the destination and enforce its own egress policy.
`EGZO_UPSTREAM_PROXY` and `EGZO_UPSTREAM_RESOLVES` are read from the environment of `egzo project up`, not stored in
`egzo.yaml`: export both whenever you run `up` (without them a later `up` removes the upstream).

## Working on the hub's own UI

Build the hub from source and run it as a process instead of the image: it restarts in a second, and the browser session
survives.

```sh
cd /path/to/egzo && make hub-build
HUB_BINARY=/path/to/egzo/bin/egzo-hub ADMIN_PASSWORD=the-one-you-set ./setup.sh
```

After a change to `hub/web/src`, `make hub-build` again, then kill and rerun the same command (it starts the hub when
nothing answers on `:8080`). `make hub-web-test` (Vitest) and `make hub-test` (Go) are the ordinary checks.

## Cleaning up

```sh
./down.sh                       # the project, then the hub
./down.sh --everything          # and the hub's database and the project's volumes
```

## The files

| | |
|---|---|
| `setup.sh`, `down.sh` | the recipe: the harness image, the hub, the project |
| `compose.yaml`, `.env.example` | the hub, when it runs as the image (`dev` by default; set a release tag there to run one) |
| `harness/` | the stand-in agent image (`Dockerfile`, `demo-tui`) |
| `demo/egzo.yaml` | the demo project, copied to `$DEMO` (default `/tmp/egzo-in-egzo/demo`) |
