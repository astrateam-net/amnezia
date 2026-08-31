# amnezia

Build shop for the [Amnezia](https://github.com/amnezia-vpn) stack. Upstream
`amneziawg-go` publishes no binary releases — only a Docker image — so there is
nothing to download for a plain Linux box. This repository builds the upstream
sources unmodified and publishes the binaries as GitHub releases.

No upstream code lives here. Each app is a recipe saying *which repository*,
*which refs count as releases*, and *how to build them*; the sources are cloned
at build time.

## Layout

```
apps/<app>/app.env          upstream URL, which tags are releases
apps/<app>/goreleaser.yaml  how it is built and packaged
scripts/build.sh            clone -> checkout ref -> stamp version -> goreleaser
scripts/latest-ref.sh       newest upstream release tag
scripts/plan.sh             what to build (also used by CI to form its matrix)
scripts/upstream.sh         refresh the reference clones in .upstream/
```

`.upstream/` holds read-only clones for reading upstream code locally, `.build/`
holds the working copies the builds actually run in. Both are gitignored.

## Local build

```sh
mise install
mise run latest amneziawg-go        # v3.1.20260828
mise run build  amneziawg-go        # -> dist/
```

The same `scripts/build.sh` runs in CI, so a green local build is a green release.

## Releasing

* **Automatic** — a scheduled run compares the newest upstream release tag with
  our releases and builds whatever is missing.
* **Manual** — Actions → *Release* → run with `app`, optional `ref`, and
  `release: true`.
* **Locally** — `GITHUB_TOKEN=... mise run release amneziawg-go v3.1.20260828`.

Release tags mirror the upstream tag, so `v3.1.20260828` here is
`amnezia-vpn/amneziawg-go@v3.1.20260828`.

## Installing on Debian

`amneziawg-go` is only the userspace daemon; the `awg` / `awg-quick` CLI comes
from [amneziawg-tools](https://github.com/amnezia-vpn/amneziawg-tools/releases),
which does publish binaries (the `ubuntu-22.04` zip runs on Debian 12+).

```sh
curl -fsSLO https://github.com/astrateam-net/amnezia/releases/latest/download/amneziawg-go_3.1.20260828_linux_amd64
sudo install -m 0755 amneziawg-go_3.1.20260828_linux_amd64 /usr/bin/amneziawg-go

sudo WG_QUICK_USERSPACE_IMPLEMENTATION=amneziawg-go awg-quick up awg0
```

## Adding an app

Create `apps/<name>/app.env` and `apps/<name>/goreleaser.yaml`, then
`mise run build <name>`. Everything else — the plan, the matrix, the schedule —
picks it up automatically.
