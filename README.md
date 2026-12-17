# tribes2-server

Docker image for a [Tribes 2](https://www.tribesnext.com/) dedicated server with the TribesNext RC2a patch, running under Wine.

- The freeware Tribes 2 release and the TribesNext patch (the files linked from tribesnext.com) are downloaded and **verified by SHA-256** in a build stage, installed under Wine there, and only the finished game tree is copied into the runtime image.
- Runs as an unprivileged user, behind `tini` (Xvfb's ready signal does not reach PID 1). No capabilities needed.
- On start the game tree is copied into `/t2` (Tribes 2 writes compiled scripts and prefs next to itself), the Wine prefix lives there too.
- A small script hook (`scripts/zz_gamewatch.cs`) logs `GW_JOIN <name>` / `GW_LEAVE <name>` (bots as `GW_BOTJOIN`/`GW_BOTLEAVE`) to `<mod>/prefs/gamewatch.log`, which is streamed to the container's stdout, so `docker logs` shows who is playing.
- GitHub Actions builds `ghcr.io/danpowell88/tribes2-server:latest` on every push and weekly.

## Run

```sh
docker run -d --name tribes2 -p 28000:28000/udp -v /path/to/t2-data:/t2 \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  -e HOSTNAME="My Tribes 2 server" ghcr.io/danpowell88/tribes2-server:latest
```

| Variable | Default | Purpose |
|---|---|---|
| `PORT` | `28000` | UDP port |
| `HOSTNAME` | `Tribes 2` | Server name |
| `MOD` | `Classic` | Mod folder (`base`, `Classic`, ...) |
| `MISSION` / `MISSION_TYPE` | `Katabatic` / `CTF` | Starting mission and type |
| `BOTS` | `6` | Bot count (0 disables bots) |
| `EXTRA_ARGS` | | Extra command-line arguments |

These are written to `base/docker_prefs.cs` on every start and override `<mod>/prefs/ServerPrefs.cs`; edit that file for everything else.

## Licence

GPL-3.0. The installer file layout (`installer-map.txt`) is derived from [sairuk/docker-tribesnext-server](https://codeberg.org/sairuk/docker-tribesnext-server) (GPL-3.0).
