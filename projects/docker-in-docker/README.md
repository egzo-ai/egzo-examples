# Docker inside an agent, with sysbox

A Claude Code agent that runs Docker in its own sandbox: its own daemon in its own container, with no host socket and no
`--privileged`.

**It needs sysbox** as the default runtime of a rootful Docker engine. Install it and make it the default as
[Using sysbox](https://github.com/egzo-ai/egzo/blob/main/docs/sysbox.md) says, then check:

```sh
egzo system check       # should name sysbox-runc as the runtime
```

Without sysbox, the agent still starts, but its Docker daemon does not, and `drop_capabilities: false` makes it root in its
container, which on a plain rootful engine is root on the host. Do not run this example there.

```sh
cd projects/docker-in-docker
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
egzo project check
egzo project up
egzo agent spawn docker --attach   # Ctrl-] detaches
```

The agent starts signed out: run `/login`, choose *Claude account with subscription*, open the link in your browser and
paste the code back. Then give it something to build and run:

```text
In /tmp/hello, write a Dockerfile FROM alpine that prints hello, and a compose.yaml that builds it. Run docker compose up --build there and tell me what it printed.
```

What makes it work, in `egzo.yaml`:

- **`image:`** is the Claude Code image with Docker inside, `egzo-harness-claude-code-docker`, of the latest egzo release.
- **`drop_capabilities: false`** lets the image's `sudo` start the daemon, as root in the container, which sysbox maps to an
  unprivileged user on the host.
- **Docker Hub's hosts in `allow:`**: the daemon pulls through the proxy like everything else. Add the registries your
  images come from.

The agent's images live in its container, and are gone when it is recreated. If the daemon does not start,
`/tmp/egzo-docker.log` in the agent says why. See
[Docker inside an agent](https://github.com/egzo-ai/egzo/blob/main/docs/images.md#docker-inside-an-agent).

## Cleaning up

```sh
egzo project down       # removes the containers; the workspace volumes stay
```
