# Tribes 2 + TribesNext RC2a dedicated server under Wine.
# Installs the freeware Tribes 2 release and the TribesNext patch (the files linked from tribesnext.com),
# verified by SHA-256, in a build stage; the runtime image carries Wine and the installed game tree.
FROM debian:trixie-slim AS install
RUN dpkg --add-architecture i386 && apt-get update && \
    apt-get install -y --no-install-recommends wine wine32:i386 xvfb xauth curl ca-certificates unzip && \
    rm -rf /var/lib/apt/lists/*
WORKDIR /dl
RUN curl -fsSL -o tribes2gsi.exe https://depot.tribes2.net/legacy/tribes2gsi.exe && \
    curl -fsSL -o TribesNext_rc2a.exe https://www.tribesnext.com/files/TribesNext_rc2a.exe && \
    curl -fsSL -o TribesNext_RC2_LinuxVersion.zip https://lutris.net/files/games/tribes-2/TribesNext_RC2_LinuxVersion.zip && \
    printf '%s\n' \
      "fe054cc0263a5a97e54d793a898ce9a471a8a5c76ad9920a64810e614b9ad58d  tribes2gsi.exe" \
      "1425a61a31b521322766c14ad0f8a17b846405f75a5bcdd631e8d9adfe4bb7d5  TribesNext_rc2a.exe" \
      "fa851f8f10d58ccec5d7163f5674024d26c86d395f8fa78d63b8ba258fb12da8  TribesNext_RC2_LinuxVersion.zip" \
      | sha256sum -c -
COPY installer-map.txt /dl/
ENV WINEPREFIX=/wine WINEARCH=win32 WINEDEBUG=-all
RUN set -e; T2=/wine/drive_c/Dynamix/Tribes2; \
    xvfb-run -a wineboot --init; wineserver -w; \
    mkdir -p /tmp/game; \
    xvfb-run -a wine /dl/tribes2gsi.exe /x 'Z:\tmp\game'; wineserver -w; \
    test -f /tmp/game/Tribes2.exe; \
    grep -v '^#' /dl/installer-map.txt | while IFS='|' read -r src dst; do \
      [ -n "$src" ] || continue; mkdir -p "$T2/$(dirname "$dst")"; mv "/tmp/game/$src" "$T2/$dst"; \
    done; \
    xvfb-run -a wine /dl/TribesNext_rc2a.exe /S; wineserver -w; \
    unzip -o /dl/TribesNext_RC2_LinuxVersion.zip -d "$T2/GameData"; \
    rm -rf /tmp/game; \
    ls "$T2/GameData" | head -50

FROM debian:trixie-slim
LABEL org.opencontainers.image.title="Tribes 2 (TribesNext) dedicated server" \
      org.opencontainers.image.source="https://github.com/danpowell88/tribes2-server" \
      org.opencontainers.image.licenses="GPL-3.0-only"
RUN dpkg --add-architecture i386 && apt-get update && \
    apt-get install -y --no-install-recommends wine wine32:i386 xvfb xauth tini && \
    rm -rf /var/lib/apt/lists/* && \
    useradd -r -u 10001 -m -d /home/t2 -s /usr/sbin/nologin t2 && mkdir -p /t2 && chown t2:t2 /t2
COPY --from=install /wine/drive_c/Dynamix/Tribes2 /opt/tribes2
COPY entrypoint.sh scripts/zz_gamewatch.cs /opt/
RUN chmod 755 /opt/entrypoint.sh
ENV PORT=28000 \
    HOSTNAME="Tribes 2" \
    MOD=Classic \
    MISSION=Katabatic \
    MISSION_TYPE=CTF \
    BOTS=6 \
    WINEDEBUG=-all \
    EXTRA_ARGS=""
# /t2: writable copy of the game tree plus the Wine prefix - persisted.
VOLUME ["/t2"]
USER t2
EXPOSE 28000/udp
ENTRYPOINT ["/usr/bin/tini", "--", "/opt/entrypoint.sh"]
