# The hub on this machine

A single `docker run` starts the hub on this machine with a random admin password:

```sh
PW=$(openssl rand -hex 12); echo "admin password: $PW"; docker run -d --rm --name egzo-hub-demo -p 8080:8080 \
  -e EGZO_PUBLIC_URL=http://localhost:8080 \
  -e EGZO_ADMIN_PASSWORD="$PW" \
  -v egzo-hub-data:/data \
  ghcr.io/egzo-ai/egzo-hub:0.23.0
```

Open http://localhost:8080 and sign in as `admin` with the password it printed. The port is published on every address of this machine so a project's link can reach it, so anyone on your network who reaches it can sign in too: this is for trying the hub on a trusted machine, over plain http. Stop it with `docker stop egzo-hub-demo`; the database stays in the `egzo-hub-data` volume.

A project on this machine links to it by naming `hub: http://localhost:8080` in its `egzo.yaml`. Run `egzo project up`, make a link code under **Settings, Links**, and run `egzo project register`. An agent's **web previews** need a preview domain and TLS and stay off on this hub; its **local ports** (`expose(..., where=local)`) work.

For a production-grade hub, with TLS, single sign-on and web previews, see [`hub/caddy-dex-github`](../caddy-dex-github) and [the hub's documentation](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md).
