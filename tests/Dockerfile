# A throwaway system for tests/run.sh: the release named by BASE, plus a user
# "dev" with passwordless sudo, which is how pvm expects to be run.
ARG BASE=ubuntu:24.04
FROM ${BASE}
RUN apt-get update -qq \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
      sudo curl jq ca-certificates >/dev/null \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -s /bin/bash dev \
 && printf '%s\n' 'dev ALL=(ALL) NOPASSWD:ALL' 'Defaults env_keep += "DEBIAN_FRONTEND"' \
      > /etc/sudoers.d/dev
ENV DEBIAN_FRONTEND=noninteractive
USER dev
WORKDIR /home/dev
