FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends ghc libghc-regex-pcre-dev cabal-install libpcre3-dev ca-certificates curl && rm -rf /var/lib/apt/lists/*
ENV LC_ALL=C.UTF-8 CABAL_DIR=/opt/cabal
RUN cabal user-config init && sed -i 's|http://hackage.haskell.org/|https://hackage.haskell.org/|' /opt/cabal/config && cabal update && cabal install --lib pcre-heavy --package-env /opt/pcre-env && chmod -R a+rX /opt/cabal /opt/pcre-env
ENV GHC_ENVIRONMENT=/opt/pcre-env
