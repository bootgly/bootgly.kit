# syntax=docker/dockerfile:1
# ============================================================================
# Bootgly PHP Framework — multi-stage image
#
#   base   → PHP 8.6 + required/recommended extensions + opcache/JIT tuning
#   kit    → base + the kit itself (framework + Console + Web + the kit entry).
#            This is what a user installs: run servers, deploy, build on it.
#
# The benchmark harness image is NOT built here — it lives in
# bootgly/bootgly_benchmarks, the repo that owns it.
#
# The build takes NOTHING from the context: it git-clones this repository at the
# release tag, with submodules, so one tag pins Bootgly, Console and Web and the
# image reproduces from the tag alone. Build it from anywhere:
#
#   docker build -f Dockerfile --target kit \
#     --build-arg BOOTGLY_VERSION=1.0.0-rc.1 -t bootgly.kit:1.0.0-rc.1 .
#
#   # a branch or another tag instead of the version tag (`--branch` takes a
#   # ref name, never a bare commit SHA):
#   docker build ... --build-arg BOOTGLY_KIT_REF=main .
#
# Consequence to accept: the build needs network, and it always builds a pushed
# ref — uncommitted work is not what lands in the image.
# ============================================================================

ARG PHP_IMAGE=php:8.6-nts-bookworm
ARG BOOTGLY_VERSION=1.7.0-rc.2
ARG BOOTGLY_FRAMEWORK_SHA=unknown
ARG BOOTGLY_FRAMEWORK_DIRTY=unknown
ARG BOOTGLY_FRAMEWORK_TRACKED_DIFF_SHA256=unknown
ARG BOOTGLY_FRAMEWORK_UNTRACKED_MANIFEST_SHA256=unknown


# ============================================================================
# Stage: base
# ============================================================================
FROM ${PHP_IMAGE} AS base

# ! Install Git, build + enable native extensions, then drop build-only libs.
#   Bundled & enabled already in the official image: opcache, openssl, posix, readline.
#   libonig-dev is needed to build mbstring; its runtime lib (libonig5) is kept.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends git libonig-dev; \
    docker-php-ext-install -j"$(nproc)" pcntl sockets shmop sysvshm sysvsem mbstring; \
    apt-get purge -y libonig-dev; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /bootgly


# ============================================================================
# Stage: kit — the product a user installs: run servers, deploy, build on it
# ============================================================================
FROM base AS kit

ARG BOOTGLY_VERSION
ARG BOOTGLY_FRAMEWORK_SHA
ARG BOOTGLY_FRAMEWORK_DIRTY
ARG BOOTGLY_FRAMEWORK_TRACKED_DIFF_SHA256
ARG BOOTGLY_FRAMEWORK_UNTRACKED_MANIFEST_SHA256
# ! The CLI reads this to word a refusal correctly: inside an image, releases
#   are image tags, so `kit upgrade` names `docker pull`, not `curl | bash`.
ENV BOOTGLY_DOCKER=1
ENV BOOTGLY_FRAMEWORK_SHA="${BOOTGLY_FRAMEWORK_SHA}" \
    BOOTGLY_FRAMEWORK_DIRTY="${BOOTGLY_FRAMEWORK_DIRTY}" \
    BOOTGLY_FRAMEWORK_TRACKED_DIFF_SHA256="${BOOTGLY_FRAMEWORK_TRACKED_DIFF_SHA256}" \
    BOOTGLY_FRAMEWORK_UNTRACKED_MANIFEST_SHA256="${BOOTGLY_FRAMEWORK_UNTRACKED_MANIFEST_SHA256}"
LABEL org.opencontainers.image.title="Bootgly Kit" \
      org.opencontainers.image.description="The Bootgly PHP Framework, ready to run: framework, Console and Web platforms, and the kit entry" \
      org.opencontainers.image.version="${BOOTGLY_VERSION}" \
      org.opencontainers.image.revision="${BOOTGLY_FRAMEWORK_SHA}" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="Bootgly" \
      org.opencontainers.image.url="https://bootgly.com" \
      org.opencontainers.image.documentation="https://docs.bootgly.com" \
      org.opencontainers.image.source="https://github.com/bootgly/bootgly.kit"

# ! The kit, fetched at its tag with its submodules — git resolves Bootgly,
#   Console and Web from the gitlinks this tag pins, so the build depends on no
#   other image and on nothing in the build context.
#
#   `.git` is then removed: the image carries the LAYOUT, not a checkout. That
#   is deliberate — `kit upgrade` inside a container would rewrite a filesystem
#   the next `docker run` throws away, so the CLI refuses it and names
#   `docker pull` instead (see KitCommand).
ARG BOOTGLY_KIT_REF=v${BOOTGLY_VERSION}
RUN set -eux; \
    git clone --depth 1 --branch "${BOOTGLY_KIT_REF}" \
        --recurse-submodules --shallow-submodules \
        https://github.com/bootgly/bootgly.kit.git /bootgly; \
    find /bootgly -name .git -prune -exec rm -rf {} +; \
    rm -f /bootgly/.gitmodules

# ! opcache + JIT tuning (wins over defaults via conf.d/zz-*) — it ships with
#   the framework, so it is installed from the clone, not from a build context
RUN cp /bootgly/Bootgly/@/__php__/zz-bootgly.ini /usr/local/etc/php/conf.d/zz-bootgly.ini
# ! The JIT on where it is safe: PHP 8.6 and later (that file says why). An ini
#   file cannot ask for the version; this one is read after it, and wins
RUN set -eu; \
    VERSION="$(php -r 'echo PHP_VERSION_ID;')"; \
    case "$VERSION" in ''|*[!0-9]*) echo "Not a PHP version: $VERSION" >&2; exit 1;; esac; \
    if [ "$VERSION" -ge 80600 ]; then \
      printf 'opcache.jit=1054\nopcache.jit_hot_func=48\nopcache.jit_hot_return=64\nopcache.jit_max_exit_counters=32768\n' > /usr/local/etc/php/conf.d/zz-bootgly.jit.ini; \
    fi
# The runtime identity: the image runs as root (privileged ports, Auto-TLS) and the
# servers demote their workers to this account — the scaffold names it, and a root
# launch with no `user:` configured takes it by default.
RUN groupadd --system bootgly && \
    useradd --system --gid bootgly --home-dir /bootgly --shell /usr/sbin/nologin bootgly
# A git identity, so every project the wizard creates here is born with its initial
# commit — the same promise the traditional install keeps. Override it with `-e`.
ENV GIT_AUTHOR_NAME="Bootgly" \
    GIT_AUTHOR_EMAIL="kit@bootgly.com" \
    GIT_COMMITTER_NAME="Bootgly" \
    GIT_COMMITTER_EMAIL="kit@bootgly.com"

# ! Make `bootgly` global. __DIR__ resolves the symlink → working base stays /bootgly.
RUN ln -s /bootgly/bootgly /usr/local/bin/bootgly && \
    chmod +x /bootgly/Bootgly/@/__docker__/entrypoint.sh

# # Server ports of the shipped demos: HTTP 8082 · HTTPS 443 · TCP 8080 ·
#   WebSocket 8083 · UDP 9999. A project of your own publishes its own port.
EXPOSE 8082 443 8080 8083 9999/udp

# ! User data. A container is ephemeral; these two are not — without them a
#   `docker pull` of the next version would throw the user's projects away.
#   Pre-created so a fresh anonymous volume inherits the layout (Docker seeds
#   an anonymous volume from the image, never a bind mount — there the CLI
#   creates what it needs on first use).
#   What the demoted workers write belongs to the runtime identity: the logs
#   (a root-owned logs/ only costs the persisted records, with a notice) and
#   the session key and records — an HTTP server launched as root refuses to
#   start over a sessions/ that is not `bootgly`'s, or that its group or others
#   can write. The storage root, pids/ and cache/ stay root's: root-run code
#   reads what cache/ holds.
RUN mkdir -p /bootgly/projects \
             /bootgly/storage/cache /bootgly/storage/locks /bootgly/storage/logs \
             /bootgly/storage/pids /bootgly/storage/queues /bootgly/storage/schedule \
             /bootgly/storage/sessions /bootgly/storage/temp /bootgly/storage/tests && \
    ln -s projects/.agents /bootgly/.agents && \
    chown bootgly:bootgly /bootgly/storage/logs /bootgly/storage/sessions && \
    chmod 0700 /bootgly/storage/sessions
VOLUME ["/bootgly/projects", "/bootgly/storage"]

# ! Runs as root, deliberately: binding :80/:443 (Auto-TLS' HTTP-01 included)
#   needs it, and the server demotes its own workers through the `user`/`group`
#   Configs. Run with `--user` to override when no privileged port is bound.

# ! The server stops on SIGTERM (graceful drain); make the contract explicit
STOPSIGNAL SIGTERM

# ! Bare interactive runs open the canonical project installer (see the script)
ENTRYPOINT ["/bootgly/Bootgly/@/__docker__/entrypoint.sh"]
CMD ["docker-default"]
