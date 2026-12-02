# syntax=docker/dockerfile:1
# Adapted from templates/Dockerfile.tmpl. The upstream installer supplies Phenix
# and its own Python/dependencies; do not install a second Phenix environment.
FROM quay.io/condaforge/miniforge3:26.7.2-0@sha256:16eff7459a31bed2d395b1df0dca220c067a3a9527981ec87dbbde2eafe474e5

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Supply the licensed installer locally. BuildKit's read-only context mount
# avoids retaining the installer in an image layer. No download credentials enter
# the Dockerfile, build arguments or image. Keep all build caches private.
RUN --network=none --mount=type=bind,source=installer,target=/installer \
    cd /installer && sha256sum --check SHA256SUMS && \
    bash Phenix-2.3-6249-Linux-x86_64.sh -b -m -p /opt/phenix-2.3-6249 && \
    mkdir -p /opt/container-info && \
    cp SHA256SUMS /opt/container-info/installer-SHA256SUMS && \
    cp /opt/phenix-2.3-6249/conda-meta/initial-state.explicit.txt /opt/container-info/conda-explicit.txt && \
    chmod -R a+rX /opt/phenix-2.3-6249 /opt/container-info

COPY --chmod=755 container-cli /usr/local/bin/phenix-cli
COPY smoke-test.py /opt/container-info/phenix-smoke-test.py
ENV PHENIX_INSTALL=/opt/phenix-2.3-6249 \
    PYTHONDONTWRITEBYTECODE=1
WORKDIR /tmp
ENTRYPOINT []
RUN --network=none phenix-cli --check-install
CMD ["phenix-cli", "--check-install"]
