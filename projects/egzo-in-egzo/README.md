# Working on egzo itself

Agents that develop egzo, in egzo: a simplified version of the project egzo's own maintainer uses. Two templates share one
image, with Go, make, shellcheck and the GitHub CLI:

| Template | Runs in | For | The repository |
|---|---|---|---|
| `claude` | a container | code, reviews, unit tests (`make test`) | a worktree, on its own branch |
| `claude-vm` | a [Kata](https://github.com/egzo-ai/egzo/blob/main/docs/kata.md) VM, with Docker inside | building the images, the specs, running a hub | a full clone |

```sh
cd projects/egzo-in-egzo
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
egzo project check
egzo project up                     # builds the agents' image too: the first time takes a few minutes
egzo agent spawn claude --attach    # Ctrl-] detaches
```

The first agent starts signed out: run `/login`, choose *Claude account with subscription*, open the link in your browser and
paste the code back. The agents after it start signed in. Then give it something to do:

```text
Read CLAUDE.md and DESIGN.md, run make test, and tell me how the proxy decides whether a host is allowed.
```

## With Docker: `claude-vm`

egzo's specs start real containers, so an agent that runs them needs a Docker of its own. `claude-vm` has one inside a VM, which
needs Kata registered with your Docker engine as the runtime `kata`:
[Using Kata Containers](https://github.com/egzo-ai/egzo/blob/main/docs/kata.md#installing-kata).

```sh
egzo agent spawn claude-vm --attach
```

- **Without Kata**, `egzo project check` warns; `claude` works all the same. On Podman, which takes no `runtime:`, delete `claude-vm` and
  its name in `spawns:`.
- **With sysbox** as the engine's default runtime instead, remove `runtime:`, `cap_add:` and `security_opt:` from the template and keep
  `drop_capabilities: false`: see [`docker-in-docker`](../docker-in-docker).
- **Its clone is in its home**: `egzo agent rm` deletes what it did not push.

To see a hub it runs on port 8080, ask it to expose its `web` port locally: it answers with an address on this machine.

## Pushing

The agents can read egzo's public repository and commit, but not push. To let them:

1. Fork egzo, and put the fork's URL in `workspaces:` in `egzo.yaml`.
2. Put a GitHub token in `.env` as `GITHUB_TOKEN`, limited to the fork.
3. Uncomment the `github` service in `egzo.yaml`, and run `egzo project up` again.

The proxy keeps the token, and the agents never see it, but they can do whatever it allows. These agents also reach any host
(`allow: ["*"]`), so what they can read, they can send out. For work on anything private, list the hosts instead.

## Agents that start agents

Linked to a [hub](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md), an agent can start others from the templates in
`spawns:` and give them work: one writes, another reviews. Uncomment `hub:`, run `egzo project up`, then `egzo project register`
with a link code from the hub. All of them share the `scratchpad` workspace.

## Other models

Add an account to `providers:` and a template that names it, as [`multi-providers`](../multi-providers) does.

## Cleaning up

```sh
egzo project down       # removes the containers; the workspace volumes stay
```
