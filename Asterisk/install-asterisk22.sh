#!/usr/bin/env bash
# Asterisk 22 LTS source installer for Ubuntu 22.04/24.04 and AlmaLinux 8/9.
# Run as root: bash install-asterisk22.sh
set -Eeuo pipefail

ASTERISK_SERIES="22"
SOURCE_URL="https://downloads.asterisk.org/pub/telephony/asterisk/asterisk-${ASTERISK_SERIES}-current.tar.gz"
BUILD_DIR="/usr/src"
RUN_USER="asterisk"
RUN_GROUP="asterisk"
JOBS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"

log() { printf '\n[%s] %s\n' "$(date '+%F %T')" "$*"; }
die() { echo "ERROR: $*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || die "Please run as root: sudo bash $0"

if [[ -r /etc/os-release ]]; then
  . /etc/os-release
else
  die "Cannot identify Linux distribution (/etc/os-release missing)."
fi

log "Detected OS: ${PRETTY_NAME:-unknown}"

case "${ID:-}" in
  ubuntu)
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
      build-essential wget curl git subversion ca-certificates pkg-config \
      autoconf automake libtool libtool-bin make gcc g++ \
      libedit-dev libjansson-dev libsqlite3-dev uuid-dev libxml2-dev \
      libncurses5-dev libncurses-dev libssl-dev libcurl4-openssl-dev \
      libnewt-dev libspandsp-dev libspeex-dev libspeexdsp-dev \
      libogg-dev libvorbis-dev libasound2-dev portaudio19-dev \
      unixodbc-dev libpq-dev libxslt1-dev libsrtp2-dev libopus-dev \
      libcap-dev libsystemd-dev xmlstarlet bison flex python3 python3-dev \
      doxygen graphviz zlib1g-dev
    ;;
  almalinux|rhel|rocky|centos)
    dnf -y groupinstall "Development Tools"
    dnf -y install \
      wget curl git subversion ca-certificates pkgconf-pkg-config \
      autoconf automake libtool make gcc gcc-c++ \
      ncurses-devel libedit-devel jansson-devel sqlite-devel libuuid-devel \
      libxml2-devel openssl-devel libcurl-devel newt-devel spandsp-devel \
      speex-devel speexdsp-devel libogg-devel libvorbis-devel alsa-lib-devel \
      portaudio-devel unixODBC-devel postgresql-devel libxslt-devel \
      libsrtp-devel opus-devel libcap-devel systemd-devel xmlstarlet \
      bison flex python3 python3-devel doxygen graphviz zlib-devel
    ;;
  *)
    die "Unsupported distribution: ${ID:-unknown}. Supported: Ubuntu and AlmaLinux/RHEL-compatible 8/9."
    ;;
esac

log "Installing Asterisk build prerequisites"
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

ARCHIVE="asterisk-${ASTERISK_SERIES}-current.tar.gz"
rm -f "$ARCHIVE"
wget -O "$ARCHIVE" "$SOURCE_URL"

log "Extracting Asterisk source"
tar -xzf "$ARCHIVE"
SOURCE_DIR="$(find "$BUILD_DIR" -maxdepth 1 -type d -name 'asterisk-22.*' -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
[[ -n "$SOURCE_DIR" && -d "$SOURCE_DIR" ]] || die "Could not locate extracted Asterisk source directory."
cd "$SOURCE_DIR"

# This helper installs/checks additional distribution-specific prerequisites.
if [[ -x contrib/scripts/install_prereq ]]; then
  contrib/scripts/install_prereq install
fi

log "Configuring Asterisk with bundled PJProject and Jansson"
./configure --with-pjproject-bundled --with-jansson-bundled

log "Compiling Asterisk using ${JOBS} parallel jobs"
make -j"$JOBS"

log "Installing Asterisk"
make install

# Create a dedicated, non-login service account.
if ! getent group "$RUN_GROUP" >/dev/null; then
  groupadd --system "$RUN_GROUP"
fi
if ! id "$RUN_USER" >/dev/null 2>&1; then
  useradd --system --home-dir /var/lib/asterisk --gid "$RUN_GROUP" \
    --shell /sbin/nologin "$RUN_USER"
fi

# Install sample configs only on a first installation; never overwrite an existing config.
if [[ ! -e /etc/asterisk/asterisk.conf ]]; then
  log "Installing sample configuration files (first installation only)"
  make samples
else
  log "Existing /etc/asterisk/asterisk.conf found; preserving current configuration."
fi

# Ensure standard runtime directories exist.
install -d -o "$RUN_USER" -g "$RUN_GROUP" \
  /var/lib/asterisk /var/log/asterisk /var/spool/asterisk \
  /var/run/asterisk /var/cache/asterisk

# Set service user/group in asterisk.conf, adding keys if absent.
ASTERISK_CONF=/etc/asterisk/asterisk.conf
if [[ -f "$ASTERISK_CONF" ]]; then
  if grep -qE '^[;[:space:]]*runuser[[:space:]]*=' "$ASTERISK_CONF"; then
    sed -i -E 's/^[;[:space:]]*runuser[[:space:]]*=.*/runuser = asterisk/' "$ASTERISK_CONF"
  else
    printf '\nrunuser = asterisk\n' >> "$ASTERISK_CONF"
  fi
  if grep -qE '^[;[:space:]]*rungroup[[:space:]]*=' "$ASTERISK_CONF"; then
    sed -i -E 's/^[;[:space:]]*rungroup[[:space:]]*=.*/rungroup = asterisk/' "$ASTERISK_CONF"
  else
    printf 'rungroup = asterisk\n' >> "$ASTERISK_CONF"
  fi
fi

chown -R "$RUN_USER:$RUN_GROUP" \
  /etc/asterisk /var/lib/asterisk /var/log/asterisk \
  /var/spool/asterisk /var/run/asterisk /var/cache/asterisk

# Install the distro service integration if provided by the Asterisk source tree.
make config
ldconfig
systemctl daemon-reload

if systemctl list-unit-files | grep -q '^asterisk\.service'; then
  systemctl enable asterisk
  systemctl restart asterisk || systemctl start asterisk
else
  log "No asterisk.service unit was installed by make config. Creating a systemd unit."
  cat >/etc/systemd/system/asterisk.service <<'UNIT'
[Unit]
Description=Asterisk PBX and telephony daemon
After=network.target

[Service]
Type=simple
User=asterisk
Group=asterisk
RuntimeDirectory=asterisk
RuntimeDirectoryMode=0755
ExecStart=/usr/sbin/asterisk -f -U asterisk -G asterisk
ExecReload=/usr/sbin/asterisk -rx 'core reload'
ExecStop=/usr/sbin/asterisk -rx 'core stop now'
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
  systemctl daemon-reload
  systemctl enable --now asterisk
fi

log "Checking installed version"
/usr/sbin/asterisk -V || true
systemctl --no-pager --full status asterisk || true

cat <<'DONE'

Asterisk 22 installation finished.

Useful commands:
  asterisk -V
  asterisk -rvvv
  asterisk -rx "core show version"
  asterisk -rx "module show"
  asterisk -rx "pjsip show transports"
  systemctl status asterisk
  journalctl -u asterisk -f

Firewall note:
  No firewall rules were changed. Configure SIP signaling and RTP ports
  for your actual deployment, and restrict SIP/AMI access to trusted IPs.
  The common RTP range is UDP 10000-20000; confirm rtp.conf before opening it.

If SELinux is enforcing on AlmaLinux, review file labels and SELinux policy
before disabling SELinux. Do not expose the Asterisk AMI port (5038) publicly.
DONE
