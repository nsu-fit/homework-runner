FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends spin gcc z3 python3 curl ca-certificates xz-utils libgmp10 libreadline8t64 libncurses6 libxml2 libstdc++6 make libc6-dev libncurses-dev libtinfo6 libbz2-1.0 zlib1g && rm -rf /var/lib/apt/lists/*
# Upstream libedit uses SONAME libedit.so.0; Ubuntu's libedit2 uses a different SONAME.
RUN set -eu; cd /tmp; curl -fsSL --retry 3 https://thrysoee.dk/editline/libedit-20250104-3.1.tar.gz -o libedit.tar.gz; echo '23792701694550a53720630cd1cd6167101b5773adddcb4104f7345b73a568ac  libedit.tar.gz' | sha256sum -c -; tar -xzf libedit.tar.gz; cd libedit-20250104-3.1; ./configure --prefix=/usr/local --enable-shared --disable-static; make -j2; make install; ldconfig; cd /tmp; rm -rf libedit*
RUN set -eu; cd /tmp; \
    file=NuSMV-2.7.1-linux64.tar.xz; \
    url=https://nusmv.fbk.eu/distrib/2.7.1; \
    curl -fsSL --retry 3 "$url/$file" -o "$file"; \
    curl -fsSL --retry 3 "$url/$file.sha256sum" -o "$file.sha256sum"; \
    hash=$(awk 'NR==1 {print $1}' "$file.sha256sum"); \
    printf '%s  %s\n' "$hash" "$file" | sha256sum -c -; \
    mkdir /opt/nusmv; tar -xJf "$file" -C /opt/nusmv; \
    bin=$(find /opt/nusmv -type f -name NuSMV | head -n 1); \
    test -n "$bin"; ldd "$bin"; ln -s "$bin" /usr/local/bin/NuSMV; \
    rm "$file" "$file.sha256sum"; \
    printf 'MODULE main\nVAR x : boolean;\nASSIGN init(x) := FALSE; next(x) := !x;\nCTLSPEC EF x\n' >/tmp/smoke.smv; \
    NuSMV /tmp/smoke.smv >/tmp/smoke.log; grep 'is true' /tmp/smoke.log; rm /tmp/smoke.smv /tmp/smoke.log

RUN apt-get update && apt-get install -y --no-install-recommends openjdk-21-jdk-headless && rm -rf /var/lib/apt/lists/*
