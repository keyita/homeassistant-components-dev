# homeassistant-components-dev

Local UAT for Home Assistant custom components. One command from inside a
component repo brings up a real, interactive Home Assistant **at the exact
version production runs**, with that component mounted.

```bash
cd ~/Projects/<your_wonderful_custom_component>
ha-local up --wait          # real HA, UI on http://localhost:8123
```

## Why this exists

The components in this workspace are HACS-shaped integrations with real pytest
suites and CI. Neither had a way to run the component in a real Home Assistant
before shipping it:

- **Unit tests** (`pytest-homeassistant-custom-component`) boot an in-process
  harness — no HTTP server, no UI, no config flow, no Lovelace, no blueprints.
- **The venv's `hass`** is whatever version that venv happens to hold.
- **`ha-config/bin/ha-check`** proves the *YAML* parses and integrations import;
  it publishes no ports and keeps no persistence, so nobody can click through a
  config flow or watch an entity update.

Meanwhile `ha-config` goes **dev → prod** in one hop. There is no UAT rung.

Version drift is the decisive problem. Four different HA versions were in play
across one workspace.

`ha-local` pins the container to prod's version, so "works here" means "works
there". The single-component case needs no configuration at all; several can be
mounted at once for the edge cases that need them.

## Install

```bash
./install.sh
```

That symlinks `ha-local` into `~/.local/bin` (the equivalent of
`ln -s "$(pwd)/ha-local" ~/.local/bin/ha-local`), warns if `~/.local/bin` is not
on `PATH`, and is idempotent. It refuses to clobber a `~/.local/bin/ha-local`
that is not this repo's link unless given `--force`.

The symlink is the supported install: it is what lets skills resolve `ha-local`
from anywhere with `command -v`, rather than hardcoding a sibling directory
that breaks the moment the repo is renamed.

No other dependency — `docker compose` (v2+) or `podman compose`, both of which
are already installed anywhere `ha-config` runs.

## Quickstart

```bash
cd ~/Projects/<your_wonderful_custom_component>
ha-local up --wait      # first boot: ~1-2 min (image pull + HA init)
ha-local url            # http://localhost:8123
```

Open the URL, onboard HA, add the integration through the UI. **That step is
manual and stays manual** — these components are config-flow based, and no
harness removes it; you do it once. giromilano talks to its API anonymously;
only if the anti-bot edge blocks anonymous requests does its setup wizard
offer a browser-harvested cookie as a fallback.

Once is enough, though. Snapshot the account you just made and every later
instance skips onboarding entirely:

```bash
ha-local seed --save test          # after onboarding the first instance
ha-local up --fresh --seed test    # a fresh instance, already logged in
```

```bash
ha-local restart        # after editing component code — re-imports in seconds
ha-local logs -f        # follow the log
ha-local logs --errors  # ERROR/CRITICAL lines from this boot, component-scoped
ha-local down           # stop, keep the config
```

`restart` is the 90% loop: the component directory is bind-mounted, so a fresh
Python process picks up your edit with **no rebuild, no recreate, and no loss of
the config entry**.

## Commands

| | |
|---|---|
| `up [--wait] [--fresh] [--strict] [--pull]` | create/start the instance |
| `down [--purge] [--yes]` | stop it (config preserved; `--purge` deletes it) |
| `restart [--wait]` | re-import edited code, keep the config entry |
| `logs [-f] [--errors] [--tail N]` | container log; `--errors` filters to ERROR/CRITICAL |
| `shell [-c CMD]` | bash inside the container |
| `url` | print the UI URL |
| `status [NAME]` | instances, state dir, container state, on-disk HA version |
| `config [--json]` | print the generated compose without starting anything |
| `test [-- ARGS]` | boot, then run pytest **host-side**, then tear down |
| `seed --save NAME` | snapshot this instance's onboarding as a named seed |
| `seed --list` / `seed --rm NAME` | list / delete seeds |

Global options go **before** the verb: `--component PATH` (repeatable), `--all`,
`--name`, `--port`, `--ha-version`, `--config FILE`, `--state-dir DIR`.

Exit codes, so scripts and skills can branch: `0` ok, `2` usage, `3` readiness
timeout, `4` pre-flight failure, `5` pytest failed.

### `--fresh` destroys your config entry

`ha-local down --purge` and `ha-local up --fresh` delete the persisted `/config`,
including the config entry you just created by hand. Neither is ever implied.
`--purge` requires `--yes`; `--fresh` keeps the old directory as
`config.old-<epoch>`.

Those `config.old-*` directories are root-owned like the rest of `/config`, so
`rm -rf` cannot touch them — `ha-local status <NAME>` lists them, and
`down --purge` is what reclaims the space. Purge means everything the instance
persisted, not just the live config.

## Seeds

HA's onboarding wizard is four steps you repeat for every instance, and the
account you create is never the thing under test. A **seed** is a snapshot of
just that: the `auth`, `onboarding`, `person`, `core.config`, `http`,
`lovelace_*` and `frontend.system_data` files from `.storage` — enough for a new
instance to come up already onboarded and already logged in.

```bash
ha-local seed --save test          # from inside a component repo, on onboarded instance
ha-local up --seed test            # new instance, onboarding skipped
ha-local up --fresh --seed test    # replace an existing config with a seeded one
ha-local seed --list               # name, date, and HA version of each seed
```

Seeds live in `<state root>/seeds/<name>/` — outside every repo, never in git.

**What a seed deliberately does not contain.** Not `core.config_entries` (no
integrations are pre-configured, and — the point — no integration credential is
ever frozen into a snapshot that gets copied around), not `core.uuid` (each
instance keeps its own identity), not the registries, recorder DB, or logs.
`up --seed` on an already-onboarded instance warns and does nothing rather than
half-overwriting it; `--fresh` is the way to re-seed.

The account is whatever the source instance's was — exactly one HA user and its
password hash, which is what makes the seed work. HA hashes it with bcrypt and
never displays it again, so if you forget it, seed from an instance where you
can still log in. The owner's **display name** in the `auth` file comes along
too; harmless locally, worth knowing before sharing a seed.

A seed records the HA version it was taken on. Booting it under a different
version warns — `.storage` migrates forward and cannot be downgraded, so a seed
is a starting point, not a portable archive.

## Configuration

Optional, and usually unnecessary — a repo with one component and a reachable
`ha-config` needs none of this. When present, `hadev.yaml` is found by walking up
from the working directory (nearest wins, no merging); CLI flags always override.

```yaml
ha_version: 2026.8.1          # default: prod's version
port: 8123                    # default: sticky, allocated per instance
tz: Europe/Rome               # default: host TZ
read_only: true               # mount components :ro (default true)
name: my-instance             # default: slug of the domains
components:                   # default: inferred from the CWD
  - ./giromilano
  - ./my-other-component
extra_mounts:
  - /absolute/path:/config/themes:ro
```

Copy `hadev.yaml.example` to start. The natural home for the multi-component case
is `~/Projects/<your_wonderful_custom_components_parent_folder>/hadev.yaml` — the parent of every
checkout, so the file belongs to the workspace rather than to any one repo.

### Per-repo manifest

`hadev.yaml` describes the *workspace*; a component repo describes *itself* with
an optional `ha-local.manifest.json` at its root:

```json
{
  "mounts": [
    "custom_components/giromilano:/config/custom_components/giromilano",
    "blueprints/automation/giromilano:/config/blueprints/automation/giromilano"
  ]
}
```

Entries are `src:dst` — `src` repo-relative, `dst` under `/config` (never
`/config` itself). Where the file exists it is **authoritative**: exactly those
mounts, in that order, nothing guessed. Where it is absent, the convention
(`custom_components/<domain>` plus `www/community/*` and
`blueprints/automation/*` enumeration) applies. A present-but-broken manifest —
unparseable, `mounts` missing or empty, absolute `src`, `dst` outside `/config` —
is a pre-flight failure (exit 4), never a silent fall-back to guessing.

Read-only and SELinux suffixes are appended by the harness; never spell them
in the manifest.

### HA version resolution

`--ha-version` → `hadev.yaml: ha_version` → `$HA_VERSION` → a sibling
`ha-config/.work/prod-version` (written by `ha-config/bin/ha-pull`) → **fail**.
External users have no `ha-config`; for them `ha_version:` in `hadev.yaml`
(or `--ha-version`) is the way to pin.

There is deliberately no `stable` fallback, unlike `ha-config/bin/_common.sh`.
A silent fallback to `stable` means quietly testing a different HA than prod —
the exact failure this tool exists to remove. Say
`ha_version: stable` explicitly if you actually want that.

## What it does under the hood

**State lives outside every repo**, in
`${XDG_STATE_HOME:-~/.local/state}/ha-local/instances/<name>/`:

```
instances/<name>/
  docker-compose.yml    regenerated on every command, byte-stable
  meta.json             instance name, port, image, domains
  compose.sha256        detects that the generated compose changed
  config/               the persisted /config (this is the point)
  config.old-<epoch>    only after `up --fresh`; removed by `down --purge`
seeds/<name>/           onboarded-identity snapshots (see Seeds above)
.lock                   one lock at the state root, held by mutating verbs
```

The lock sits at the root rather than per instance because an instance's name —
and so its state dir — is only known after discovery, and discovery allocates a
port. Locking later would let two concurrent `up` calls race for one port.

Every `/config`-side **mountpoint** is created as the host user before the
container starts. Docker creates a missing bind-mountpoint itself, as container
root — which under rootful docker is host root, so it would come out
root-owned. Pre-creating the parents is not enough; Docker creates the *leaf*,
so `blueprints/automation/<domain>` and `www/community/<card>` are created
explicitly.

Files Home Assistant writes into the rest of `/config` — the log, the recorder
DB, `.storage/*`, and the `blueprints/script/homeassistant/` set it installs —
are still root-owned, and unavoidably so: HA runs as root in there. That is why
`down --purge` prunes **container-side as root before** the host `rm`; the host
alone could not remove that tree.

Invariant: **`ha-local` never writes inside a component repo.** A dirty working
tree stays dirty, `git status` stays meaningful, and you can test uncommitted
code.

**Mounts are subdirectories, not the repo root.** Mounting the root would drop
`tests/`, `.venv/` and `.git/` into HA's `custom_components`, and the integration
would not be importable at all. For each component root `R` and domain `D`:

| source | target |
|---|---|
| `R/custom_components/D` | `/config/custom_components/D` |
| `R/www/community/X` | `/config/www/community/X` |
| `R/blueprints/automation/X` | `/config/blueprints/automation/X` |

`www/community/*` and `blueprints/automation/*` are **enumerated**, not derived
from the domain: a card can ship under a name that differs from its domain.
Any missing mount source is a pre-flight failure — otherwise Docker silently
creates it as an empty root-owned directory and HA loads an empty component.
A repo's `ha-local.manifest.json` (above) replaces this table with an explicit
list.

**The container runs the production startup path** — no `command:` is passed.
The image's `/init` runs s6 unless given arguments, so omitting them gives a
correct PID 1, `TZ` propagation, and an in-UI "Restart Home Assistant" that
restarts HA rather than the container.

**Components are mounted `:ro` with `PYTHONDONTWRITEBYTECODE=1`.** Docker here is
rootful, so container root *is* host root — without both, `__pycache__`
directories land in your working tree owned by root. HA never writes into an
integration directory, so read-only costs nothing.

**Ports bind to `127.0.0.1`.** A fresh HA with no auth should not be on the LAN.
Set `HA_LOCAL_BIND=0.0.0.0` for phone testing.

**Readiness and errors are scoped to the current boot** via
`docker logs --since $(docker inspect -f '{{.State.StartedAt}}' ...)`. Without
`--since`, the *previous* run's `Home Assistant initialized` line is still in the
buffer and a restart reports ready instantly — you then debug a phantom.

`default_config` pulls `bluetooth`, `usb`, `cloud` and `zeroconf`, none of which
can succeed in a bridge-networked container. That noise is reported as counts and
never fails an interactive run. Only component-scoped `ERROR`/`CRITICAL` lines —
or `Setup failed for custom_components.`, which HA logs while staying up and
looking healthy with zero entities — can fail a run, and only under `--strict`.

### `test` runs pytest on the host

Not in the container: `pytest-homeassistant-custom-component` pins its own HA and
would fight the prod-version pin. Interpreter precedence is
`./.venv/bin/pytest` → `uv run pytest` → `python3 -m pytest` → fail with the
exact bootstrap command. The component's own `setup.cfg` drives it. `ha-local`
never builds an environment from `requirements.test.txt`, whose pins are stale
enough to poison one — it prints the HA version under test so any drift is
visible rather than silent.

## Troubleshooting

| symptom | cause |
|---|---|
| `production HA version unknown` | no `ha-config/.work/prod-version`; run `ha-config/bin/ha-pull` or set `ha_version:` |
| component missing from HA | check `ha-local logs --errors` for `Setup failed for custom_components.` |
| `manifest domain 'x' != directory 'y'` | HA imports `custom_components.<dirname>`; they must match |
| `ha-local.manifest.json: mounts missing/empty/not an array` (or `src must be repo-relative` / `dst must be under /config`) | broken per-repo manifest; fix the file — it never falls back to guessing |
| port already in use | `ha-local status`, then `--port` or `--name` |
| `--fresh`/`--purge` errors on permissions | config dir owned by root; re-run — `ha-local` prunes it container-side |
| edits not taking effect | `ha-local restart`; if mounts changed, use `up` (restart warns you) |
| onboarding wizard on every instance | no seed; `seed --save NAME` once, then `up --seed NAME` |
| `up --seed` says the seed is ignored | instance already onboarded; `up --fresh --seed NAME` |
| a `config.old-*` dir won't `rm` | root-owned by design; `down --purge` removes it |
