# Claude Code, OpenCode and Codex

Three agents on one workspace, a clone of egzo's own repository: Claude Code, OpenCode and Codex. Each has an egress profile
of its own, which reaches its own provider and nothing of the others'.

```sh
cd projects/multi-providers
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
$EDITOR .env                        # OPENCODE_API_KEY
egzo project check
egzo project up
egzo agent spawn claude --attach    # Ctrl-] detaches
egzo agent spawn opencode --attach
egzo agent spawn codex --attach
```

How each one signs in (details in [Supported harnesses](https://github.com/egzo-ai/egzo/blob/main/docs/harnesses.md)):

| Agent | Signs in with | How |
|---|---|---|
| `claude` | a Claude subscription | the first agent starts signed out: run `/login`, choose *Claude account with subscription*, open the link and paste the code back |
| `opencode` | the key of an OpenCode Go (or Console) workspace | `OPENCODE_API_KEY` in `.env`: a service account's key, from the [Console](https://opencode.ai/console) ([how](https://github.com/egzo-ai/egzo/blob/main/docs/harnesses.md#getting-the-key-for-an-opencode-go-subscription)) |
| `codex` | a ChatGPT Plus or Pro account | the first agent shows Codex's sign-in screen: pick *Sign in with Device Code* |

The proxy keeps each sign-in, and every agent after the first of its kind starts signed in. The agents hold stand-ins, never
the real tokens. An API key works instead of a sign-in for each of them (`anthropic`, `openai`): see the same page.

Without an OpenCode key, remove the `opencode` profile and agent from `egzo.yaml` (and the line from `.env`): `egzo project
check` fails on a secret that is missing.

Each agent works in its own worktree, on a branch of its own, so the same task given to two of them gives two branches to
compare:

```sh
egzo agent spawn claude -m "Write NOTES.md: how the proxy keeps credentials out of the agents"
egzo agent spawn codex -m "Write NOTES.md: how the proxy keeps credentials out of the agents"
egzo ps
```

## Your own repository

Put its URL in `workspaces:` in `egzo.yaml`. A private repository, or pushing, needs a GitHub token: add
`github: env/GITHUB_TOKEN` to the services of each profile that needs it, and `GITHUB_TOKEN` in `.env`, then run
`egzo project up` again. See [Workspaces](https://github.com/egzo-ai/egzo/blob/main/docs/workspaces.md).

## Cleaning up

```sh
egzo project down       # removes the containers; the workspace volumes stay
```
