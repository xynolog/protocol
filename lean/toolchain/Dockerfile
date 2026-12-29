# Lean's image: the release lean/lean-toolchain names. ci-images.json names what
# it is made from, which is all the build is handed.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}
RUN apt-get update && apt-get install --yes --no-install-recommends ca-certificates curl zstd \
    && rm -rf /var/lib/apt/lists/*
COPY lean/lean-toolchain lean/toolchain/lean.sha256 /tmp/
RUN set -eu; \
    cd /tmp; \
    version="$(sed -n 's|^leanprover/lean4:v||p' lean-toolchain)"; \
    case "$(uname -m)" in x86_64) system=linux ;; *) system="linux_$(uname -m)" ;; esac; \
    archive="lean-$version-$system.tar.zst"; \
    grep -F "  $archive" lean.sha256 > archive.sha256; \
    curl --fail --silent --show-error --location --retry 3 --remote-name \
      "https://github.com/leanprover/lean4/releases/download/v$version/$archive"; \
    sha256sum --check archive.sha256; \
    mkdir /opt/lean; \
    tar --zstd -xf "$archive" -C /opt/lean --strip-components=1; \
    rm "$archive" archive.sha256
ENV PATH="/opt/lean/bin:${PATH}"
COPY lean/toolchain/NOTICE /
