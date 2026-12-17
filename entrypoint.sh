#!/bin/sh
# Keep a writable copy of the game in /t2 (Tribes 2 writes compiled scripts and prefs next to itself),
# write the server prefs from the environment on first start, then run the dedicated server under Wine.
set -eu
export WINEPREFIX=/t2/wine WINEARCH=win32 HOME=/t2
G=/t2/Tribes2/GameData
if [ ! -f /t2/Tribes2/.installed ] || [ /opt/tribes2/GameData/Tribes2.exe -nt /t2/Tribes2/.installed ]; then
  echo "Copying game files into /t2 ..."
  mkdir -p /t2/Tribes2
  cp -a /opt/tribes2/. /t2/Tribes2/            # overwrite game files; prefs are only created below if missing
  touch /t2/Tribes2/.installed
fi
[ -d "$WINEPREFIX" ] || { xvfb-run -a wineboot --init; wineserver -w; }
# Settings from the environment. autoexec.cs runs again after the mod's prefs/ServerPrefs.cs is loaded,
# so these win; edit <mod>/prefs/ServerPrefs.cs for everything else.
bots_on=0; [ "$BOTS" -gt 0 ] && bots_on=1
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
mkdir -p "$G/base/scripts/autoexec"
cat > "$G/base/docker_prefs.cs" <<PREFS
\$Host::GameName = "$(esc "$HOSTNAME")";
\$Host::Port = $PORT;
\$Host::BotsEnabled = $bots_on;
\$Host::BotCount = $BOTS;
\$Host::Map = "$(esc "$MISSION")";
\$Host::MissionType = "$(esc "$MISSION_TYPE")";
\$Host::Password = "";
PREFS
# Join/leave logging hook (always refreshed from the image) and console.log -> container stdout.
# Scripts resolve inside the mod folders (base is always on the path): the hook goes in
# base/scripts/autoexec, and base/autoexec.cs (run again after prefs load) applies docker_prefs.cs.
cp -f /opt/zz_gamewatch.cs "$G/base/scripts/autoexec/zz_gamewatch.cs"
touch "$G/base/autoexec.cs"
grep -q 'docker_prefs.cs' "$G/base/autoexec.cs" || printf '%s\n' 'exec("docker_prefs.cs");' >> "$G/base/autoexec.cs"
find "$G" -name '*.dso' -delete
for d in "$G/prefs" "$G/$MOD/prefs" "$G/base/prefs"; do mkdir -p "$d"; : > "$d/gamewatch.log"; done
tail -n0 -q -F "$G/prefs/gamewatch.log" "$G/$MOD/prefs/gamewatch.log" "$G/base/prefs/gamewatch.log" 2>/dev/null &
cd "$G"
exec xvfb-run -a -s "-screen 0 640x480x16" wine Tribes2.exe -dedicated -online -port "$PORT" -mod "$MOD" \
  -mission "$MISSION" "$MISSION_TYPE" ${EXTRA_ARGS}
