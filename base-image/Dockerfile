# ACE base image: Ubuntu + IBM ACE 12 runtime. Built once, reused by every pipeline run.
FROM ubuntu:24.04
ENV LICENSE=accept

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates procps \
 && rm -rf /var/lib/apt/lists/*

# Unpack ACE from the tarball (mounted only during the build, so it doesn't bloat the image)
RUN --mount=type=bind,source=ace.tar.gz,target=/tmp/ace.tar.gz \
    mkdir -p /opt/ibm/ace-12 \
 && tar -xzf /tmp/ace.tar.gz --strip-components=1 -C /opt/ibm/ace-12 \
 && rm -rf /opt/ibm/ace-12/tools \
 && groupadd -f mqbrkrs \
 && /opt/ibm/ace-12/ace make registry global accept license silently \
 && useradd --uid 1001 --create-home --home-dir /home/aceuser --shell /bin/bash -G mqbrkrs aceuser \
 && chown -R aceuser:mqbrkrs /var/mqsi

# Run as a normal user (not root) and create an empty integration server work directory
USER aceuser
WORKDIR /home/aceuser
RUN bash -c ". /opt/ibm/ace-12/server/bin/mqsiprofile && mqsicreateworkdir /home/aceuser/ace-server"
