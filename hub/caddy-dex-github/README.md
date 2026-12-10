# The hub behind Caddy, with sign-in with GitHub

One way to run [the hub](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md) for a team, with tools egzo does not ship:
Caddy in front, with certificates from Let's Encrypt over the DNS challenge at Cloudflare, and sign-in with GitHub through
Dex, with no password. The hub works behind any proxy that does
[what has to be in front](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md#what-has-to-be-in-front), with any OpenID
Connect provider; this is an example of putting it together, not a part of egzo.

| File | |
|---|---|
| `compose.yaml` | Caddy, the hub and Dex, and their versions |
| `.env.example` | everything you set: host names, tokens, the GitHub app. Copy it to `.env` |
| `Caddyfile` | TLS for the three host names, and where each goes |
| `caddy/Dockerfile` | Caddy with the Cloudflare plugin, built on this machine |
| `dex.yaml.tpl` | Dex with GitHub as its only connector, filled in from the environment when Dex starts |

It uses three host names:

| Host | Serves |
|---|---|
| `hub.example.com` | the web UI, and the address projects name in `hub:` |
| `auth.example.com` | Dex, between the hub and GitHub |
| `*.egzo-preview.example.net` | the [previews](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md#previews), on a domain of their own |

Caddy gets every certificate from Let's Encrypt over the DNS challenge at Cloudflare, the wildcard included, so no port has to
be open for it. Caddy has no DNS provider built in, so compose builds its image with the Cloudflare plugin on this machine, as
Caddy's docs do ([Caddy is built here](#caddy-is-built-here)). GitHub's OAuth apps do not speak OpenID Connect, so Dex sits in
between: the hub signs people in at Dex, and Dex sends them to GitHub.

## Setting it up

Before starting:

1. **DNS.** Both domains at Cloudflare, a record to this machine for each host, and `*` in the preview domain. Make them DNS
   only (grey cloud): Cloudflare's proxy would end TLS itself.
2. **A Cloudflare API token** for both zones, with the permissions
   [the plugin asks for](https://github.com/caddy-dns/cloudflare#configuration).
3. **A GitHub OAuth app** (Settings, Developer settings, OAuth Apps, of your organization or your account) with the callback
   URL `https://auth.example.com/dex/callback`. With `GITHUB_ORG` set, only the organization's members get through, and an
   organization that restricts third-party access has to approve the app.

```sh
git clone https://github.com/egzo-ai/egzo-examples.git
cd egzo-examples/hub/caddy-dex-github
cp .env.example .env            # the host names, the tokens, the GitHub app, a password for the first start
docker compose up -d            # the first start builds Caddy: a few minutes
```

**The first start links `admin` to GitHub.** The password sign-in can only be turned off once an operator signs in with
GitHub, so `.env` starts with `EGZO_LOCAL_LOGIN=true` and `EGZO_ADMIN_PASSWORD`. Open `https://hub.example.com`, sign in as
`admin`, open your account (your name at the bottom of the sidebar), click **Link** and sign in with GitHub. Then set
`EGZO_LOCAL_LOGIN=false` in `.env`, remove the password and run `docker compose up -d` again. The sign-in page now has
**Sign in with GitHub** only, and `admin` is your GitHub account.

Then [invite](https://github.com/egzo-ai/egzo/blob/main/docs/hub-access.md#invites) the team, and link projects to the hub:

```yaml
hub: https://hub.example.com
```

- **Everyone needs a GitHub account**, the viewer of a preview included: with the password off, an invite has no **Create an
  account**.
- **The hub reaches Dex through Caddy**, at `https://auth.example.com`, on the compose network (`auth.example.com` is an alias
  of Caddy there), so the machine does not have to reach its own public address.
- **`EGZO_TRUSTED_PROXIES` is Caddy's fixed address**, `172.29.80.10`. When `172.29.80.0/24` is taken where it runs, change
  the subnet and both addresses in `compose.yaml`.
- **Off the internet**: publish `443` on a private address only (`"100.101.102.103:443:443"` for a tailnet). The certificates
  still come over DNS; people and projects then need to reach that address. For projects outside it, the link endpoint can
  have a host of its own, public while the UI is not
  ([Reaching it](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md#reaching-it)).
- **Back up `hub-data`**, the hub's database. Dex and Caddy make theirs again (Caddy asks for new certificates).

## Updating

Every version is pinned in `compose.yaml`: the hub, Dex, Caddy and the Cloudflare plugin. To update to the versions of this
repository:

```sh
git pull && docker compose up -d
```

To pick a version yourself, change it in `compose.yaml` and run `docker compose up -d`.

The hub and Dex are images that compose pulls. Before 1.0 a hub release with a new database schema refuses the old database:
see [Settings](https://github.com/egzo-ai/egzo/blob/main/docs/hub.md#settings).

### Caddy is built here

Caddy has no DNS provider built in, and the DNS challenge needs one (Let's Encrypt issues the previews' wildcard certificate
only over DNS). Caddy's own docs build the provider in with `xcaddy`, and so does `caddy/Dockerfile`. There is no image to
pull: compose builds it on this machine.

- **The two versions name the image**, `egzo-hub-caddy:2.11.9-cloudflare-v0.2.4`: change the build arguments and the tag
  together. A new tag does not exist yet, so `docker compose up -d` builds it, then recreates Caddy with it. No `--build` is
  needed.
- **The build compiles Go**: a few minutes, about 1 GB of memory, and the `caddy:<version>-builder` image to pull. Caddy keeps
  serving on the old image until the new one is built.
- **The image is never pulled** (`pull_policy: never`), so `docker compose pull` skips it, and a name on a registry cannot
  replace it.
- **A failed build changes nothing running.** Put the old versions back in `compose.yaml` to stay where you were.
- **Old images stay.** `docker image ls egzo-hub-caddy` lists them, and `docker image rm egzo-hub-caddy:<old tag>` removes
  one.
- To build it again at the same versions (to pick up a newer base image), run `docker compose build --pull caddy`, then
  `docker compose up -d`.
