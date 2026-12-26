# One Claude Code agent

One Claude Code agent in a sandbox, on a clone of egzo's own repository. It is close to what `egzo project wizard` writes in a
repository of yours; the differences are the repository, and `github.com` allowed so the agent can fetch from it.

```sh
cd projects/simple
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
egzo project check
egzo project up                     # the proxy, the control sidecar, and the clone of the repository
egzo agent spawn claude --attach    # Claude Code in its sandbox; Ctrl-] detaches
```

The first agent starts signed out: run `/login` in it, choose *Claude account with subscription*, open the link in your
browser and paste the code back. The proxy keeps the sign-in, and every agent after the first starts signed in. A `claude
setup-token` token or an API key works too: see [Claude Code](https://github.com/egzo-ai/egzo/blob/main/docs/harnesses.md#claude-code).

Each agent works in its own worktree, on a branch of its own. More of them:

```sh
egzo agent spawn claude -m "Read the README and tell me what this project does"
egzo ps
egzo agent attach claude-2
```

## Your own repository

Put its URL in `workspaces:` in `egzo.yaml`. A private repository, or pushing, needs a GitHub token: uncomment the `github`
service in `egzo.yaml` and `GITHUB_TOKEN` in `.env`, then run `egzo project up` again. See
[Workspaces](https://github.com/egzo-ai/egzo/blob/main/docs/workspaces.md).

## Linked to a hub

[The quick start](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md) starts a hub on this machine with one `docker run`. Uncomment the `hub:` line in `egzo.yaml` (`http://localhost:8080`), run `egzo project up`, then `egzo project register` with a link code from the hub. On rootless Podman the hub address is `http://host.containers.internal:8080` instead: see [Rootless Podman](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md#rootless-podman).

## Cleaning up

```sh
egzo project down       # removes the containers; the workspace volumes stay
```
