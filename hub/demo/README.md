# The hub on this machine

The hub, egzo's web UI, on this machine, with a password you know, and [`projects/simple`](../../projects/simple) linked
to it. It is for trying the hub: plain http, one password. For a team, see [`caddy-dex-github`](../caddy-dex-github).

`docker compose` runs the hub. It cannot run the project, which `egzo project up` drives itself, so there are two steps.

**1. The hub**, on http://localhost:8080:

```sh
cd hub/demo
cp .env.example .env            # set EGZO_ADMIN_PASSWORD in it
docker compose up -d
```

Open http://localhost:8080 and sign in as `admin`, with the password you set in `.env`.

**2. A project linked to it.** Uncomment the `hub:` line in `projects/simple/egzo.yaml`:

```yaml
hub: http://172.17.0.1:8080
```

```sh
cd ../../projects/simple
cp .env.example .env
sed -i "s/^EGZO_PROJECT_SECRET_KEY=.*/EGZO_PROJECT_SECRET_KEY=$(openssl rand -hex 32)/" .env
egzo project up                     # link: not registered: run `egzo project register`
egzo project register               # asks for a link code
```

In the hub, open **Settings, Links**, click **Link a project**, and paste the code it shows into `egzo project register`.
The project is now on the hub's front page: spawn its `claude` agent there, and attach to it in the browser. An agent
spawned with `egzo agent spawn` shows up there too.

`egzo project check` and `register` warn that the hub is plain `http://`: anyone on the way could pose as the hub. Here the
way is this machine only.

## The two addresses

- **`http://localhost:8080`** is what your browser uses (`EGZO_PUBLIC_URL`).
- **`http://172.17.0.1:8080`** is what the project names in `hub:` (`EGZO_LINK_URL` in `.env`). The project's link runs
  in a container, where `localhost` is the link itself. `172.17.0.1` is Docker's default bridge gateway on Linux, and the
  hub's published port answers there from the project's containers.

The two must say the same: a link proves its key for the exact address the hub is told.

**On rootless Podman** the gateway is not the host. Use `http://host.containers.internal:8080`, in `EGZO_LINK_URL` in
`.env` and in `hub:`. If neither works where you are, use this machine's address on your network (`hostname -I`), in both
places.

Port 8080 is published on every address of this machine, so the project's containers reach it: anyone on your network who
reaches it can sign in with the password in `.env`. Change it there if that is more than you, and run `docker compose up -d`
again.

## Upgrading

```sh
git pull && docker compose up -d
```

The hub's version is the image tag in `compose.yaml`. Before 1.0 a hub release with a new database schema refuses the old
database ([Settings](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md#settings)): for this demo, start over with
`docker compose down -v && docker compose up -d`, and register the project again.

## Cleaning up

```sh
cd ../../projects/simple && egzo project down       # the project, which the hub then forgets
cd ../../hub/demo && docker compose down -v         # the hub and its database
```
