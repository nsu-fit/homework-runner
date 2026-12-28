FROM debian:trixie-slim
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends make g++-mingw-w64-x86-64-posix wine64 libz-mingw-w64 openjdk-21-jdk-headless ca-certificates curl && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL --retry 3 https://raw.githubusercontent.com/nsu-fit/TVDSL/99c81804826546de8ce0b5923f0d29ec570ede98/project/runtime/funny-runtime.jar -o /runtime.jar && echo 'e2e9fdad4b45f351803ac28ff43d9ff65f98059a01fb497060b000c4730f60cc  /runtime.jar' | sha256sum -c -
