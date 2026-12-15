# transmission-image

`transmission-daemon` built from the upstream release tarball on Alpine.

## Setup

```sh
git clone git@github.com:neutronab/transmission-image.git && cd transmission-image
cp example.compose.yaml compose.yaml
mkdir tdir data
echo '{"download-dir": "/data"}' > tdir/settings.json
$EDITOR compose.yaml
docker compose up -d --build
```

Ideally use an already existing directory for data if you want to keep the
`user`.

## Settings

Before first start, `tdir` is empty. After running once, it should be filled
with per-service configs of each transmission. To make the configuration
kinda-shared-but-can-be-changed-per-instance, it's actually being rebuilt by
entrypoint on each start. It goes like this:

read instance own /config/settings.json (likely `tdir/transmission-foo-01` or w/e)
-> overwrite with fields from shared settings.json
-> overwrite with fields from `TRANSMISSION_SETTINGS` env var

So you can share most of the settings but overwrite a single variable, most
likely `rpc-port`, and maybe `peer-port` stuff. I personally use `host`
networking and `peer-port-random.*` with a proper range forwarded on the router.

Changes made in the web UI are saved to the instance's own `settings.json`, but
a key that is also set in the shared `settings.json` or in
`TRANSMISSION_SETTINGS` keeps its web UI value only until the next restart.

## Without compose

Without `TRANSMISSION_INSTANCE`, `/config` itself is the instance's config
directory. `settings.json`, torrents and resume files go straight into it, and
there is no shared base. `TRANSMISSION_SETTINGS` still overrides
`settings.json` on every start.

```sh
# --build-arg TRANSMISSION_VERSION=4.1.4 to pin a version
docker build -t transmission-image .
mkdir tdir data
docker run -d --name transmission --network host --user "$(id -u):$(id -g)" \
    -v "$PWD/tdir:/config" -v "$PWD/data:/data" \
    -e TRANSMISSION_SETTINGS='{"download-dir": "/data"}' \
    transmission-image
```

## Generating a base config

This prints every setting with its default value, without starting the daemon:

```sh
docker run --rm --entrypoint transmission-daemon transmission-image \
    --dump-settings > tdir/settings.json
# with compose, using any service from compose.yaml:
docker compose run --rm --entrypoint transmission-daemon <service> \
    --dump-settings > tdir/settings.json
```

The default `download-dir` points into the container's home directory, if you
want to download data so change it to a passed volume.

- **Without compose:** this is the instance's own `settings.json`, so the full
  dump is fine. Generate it before the first start.
- **With compose:** this is the shared base, so keep only the keys you change.
  Every key in the shared file is applied again on each start, so a full dump
  there would undo whatever any instance changes in its web UI.
