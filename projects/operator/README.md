# The operator pattern

An agent that looks after your other egzo projects. Ask it in plain words ("let the coder reach pypi.org", "add a reviewer on
Codex", "upgrade egzo") and it writes the change to `egzo.yaml`, then asks you to approve the job that applies it.

- **It reads your projects, and cannot change them.** Each project directory is mounted read-only, by its path.
- **It has no access to this machine.** Only its jobs do, with ssh, and the key stays in egzo's proxy.
- **You approve every run.** The hub shows the scripts, the arguments and the patch. One approval covers one run of exactly those files.

```text
you ──ask──▶ operator ──run_job──▶ hub ──you approve──▶ job ──ssh──▶ this machine: patch egzo.yaml, egzo project up
                 └── reads ~/projects/... (read-only)
```

## What you need

- A [hub](https://github.com/egzo-ai/egzo/blob/main/docs/quick-start.md) on this machine: jobs are approved there, by an admin or
  owner of the project.
- An ssh server on this machine that containers can reach, and `patch` and `curl`.
- This repository cloned in your home, as `~/egzo-examples`. Elsewhere, change the path in `prompts/operator.md`.

The example manages one project, [`projects/simple`](../simple). Set that one up first, or see
[your own projects](#your-own-projects).

## 1. Move the secrets out of the projects

The agent can read everything in a directory you mount, `.env` included, even read-only. For each project it manages, keep the file
elsewhere and leave a link, which egzo follows and the agent's sandbox cannot:

```sh
cd ~/egzo-examples/projects/simple
mkdir -p -m 700 ~/.config/egzo-env
mv .env ~/.config/egzo-env/simple.env
ln -s ~/.config/egzo-env/simple.env .env
```

A project that keeps its secrets in a [vault](https://github.com/egzo-ai/egzo/blob/main/docs/project-file.md#vaults-and-secrets)
such as `pass` has nothing to move, but a job must be able to unlock it with nobody at the keyboard.

## 2. Give the jobs a key

A key pair for this only. `restrict` turns off forwarding and terminals:

```sh
cd ~/egzo-examples/projects/operator
cp .env.example .env && chmod 600 .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env

ssh-keygen -q -t ed25519 -N '' -C egzo-operator -f ./key
mkdir -p -m 700 ~/.ssh
echo "restrict $(cat key.pub)" >> ~/.ssh/authorized_keys
sed -i '/^OPERATOR_SSH_KEY=/d' .env
echo "OPERATOR_SSH_KEY='$(cat key)'" >> .env
rm key key.pub
```

Then tell `egzo.yaml` who to log in as, and which host key to expect:

```sh
sed -i -e "s|user: CHANGE-ME|user: $(id -un)|" \
  -e "s|host_key: SHA256:A*|host_key: $(ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub | cut -d' ' -f2)|" egzo.yaml
```

`host: 172.17.0.1` is this machine on Docker's default bridge. If yours differs, or on Podman, put the machine's LAN address. A
firewall must let containers reach port 22.

## 3. Start it

```sh
egzo project check
egzo project up
egzo project register                 # with a link code from the hub: Settings, Links
egzo agent spawn operator --attach    # /login the first time; Ctrl-] detaches
```

Ask for something small:

```text
Let the agents of the project simple reach pypi.org and files.pythonhosted.org.
```

It answers with a job request. Open it from the hub's inbox, read `change.patch` and the command, then approve or deny. The result
goes back to the agent, and the job's page keeps the files, the output and who approved.

## The scripts

The agent copies these from `jobs/` into its requests, so you learn to recognise them and only the patch is new:

| | |
|---|---|
| `on-host.sh` | runs in the job: copies the bundle to a temporary directory of the host and runs one of its scripts there |
| `apply.sh` | applies `change.patch` to a project, runs `egzo project check` then `up`, and puts the files back if either fails |
| `upgrade.sh` | installs a release of egzo, then runs `up` in each project |

For anything else, such as removing a stale agent, the agent writes a short script. Read those more closely.

## Your own projects

For each project, three lines:

1. `egzo.yaml`, under `workspaces:`: `shop: { volume: ~/projects/shop }`
2. `egzo.yaml`, in the operator's `workspaces:`: `"shop:ro"`
3. `prompts/operator.md`, in the table: `shop` and `~/projects/shop`

Move its `.env` out as above, run `egzo project up`, and replace the agent: its template changed, so it is stale.

## What to know

- **An approved job can do anything your account can.** It is a shell on this machine, as you: the approval is the protection. Deny
  what you do not understand; the reason you give goes back to the agent.
- **Keep the `:ro`.** Without it, the agent could change a project's `egzo.yaml` with no approval, and your next `egzo project up`
  would apply it.
- **Changing a template makes its running agents stale**, and `up` refuses until they are removed, which deletes their homes. The
  operator asks first.
- **It does not manage itself.** Applying this project restarts the link that runs its jobs. After an upgrade, run `egzo project up`
  here by hand.
- **Killing a job does not stop its script on the host.** The same goes for a timeout: egzo stops the container, and the script runs
  to its end, so that a change is never left half applied. To stop it, end its process on the host.

More: [jobs](https://github.com/egzo-ai/egzo/blob/main/docs/jobs.md),
[what an approver should check](https://github.com/egzo-ai/egzo/blob/main/docs/jobs.md#what-an-approver-should-check),
[ssh to servers](https://github.com/egzo-ai/egzo/blob/main/docs/sandboxing.md#ssh-to-servers).

## Cleaning up

```sh
egzo project down --force                             # removes the agent and the containers; the workspace volumes stay
sed -i '/ egzo-operator$/d' ~/.ssh/authorized_keys    # the key
```
