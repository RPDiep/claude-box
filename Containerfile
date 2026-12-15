# Claude Desktop in a container: Fedora 45 runtime, Claude Desktop from Anthropic's signed apt repo.
# Built and run by bin/claude-box.

# Stage 1: apt fetches the .deb and checks it against the signed repo index.
FROM docker.io/library/debian:13 AS fetch
# Changes daily (set by claude-box build), so the layers below are not reused from cache.
ARG CACHEBUST
COPY claude-desktop.asc /tmp/claude-desktop.asc
RUN apt-get update -q && apt-get install -yq --no-install-recommends ca-certificates gpg \
 && gpg --dearmor -o /usr/share/keyrings/claude-desktop.gpg /tmp/claude-desktop.asc \
 && echo "deb [signed-by=/usr/share/keyrings/claude-desktop.gpg] https://downloads.claude.ai/claude-desktop/apt/stable stable main" \
      > /etc/apt/sources.list.d/claude-desktop.list \
 && apt-get update -q && cd /tmp && apt-get download -q claude-desktop \
 && dpkg-deb -x claude-desktop_*.deb /out \
 && dpkg-deb -f claude-desktop_*.deb Version > /out/usr/lib/claude-desktop/.deb-version

# Stage 2: the runtime.
FROM registry.fedoraproject.org/fedora:45
ARG CACHEBUST
RUN dnf -y install --setopt=install_weak_deps=False \
      gtk3 libnotify nss alsa-lib at-spi2-core libdrm mesa-libgbm mesa-libEGL mesa-dri-drivers mesa-vulkan-drivers \
      libxcb libXtst libuuid libsecret pipewire-libs glib2 \
      google-noto-sans-fonts google-noto-color-emoji-fonts dejavu-sans-mono-fonts glibc-langpack-en \
      git openssh-clients ripgrep jq python3 which procps-ng findutils diffutils less curl unzip tar \
      nodejs nodejs-npm \
 && dnf clean all
COPY --from=fetch /out/usr/lib/claude-desktop /opt/claude-desktop
COPY --from=fetch /out/usr/share/icons /usr/share/icons
# No setuid in a rootless container; Chromium's user-namespace sandbox is used instead.
RUN chmod u-s /opt/claude-desktop/chrome-sandbox \
 && ln -s /opt/claude-desktop/claude-desktop /usr/local/bin/claude-desktop
# Links and files open on the host through the desktop portal (no browser in here).
COPY xdg-open /usr/local/bin/xdg-open
LABEL org.opencontainers.image.title="claude-box"
