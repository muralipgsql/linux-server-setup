#!/usr/bin/env bash
# Asterisk 22 LTS source installer for Ubuntu 22.04/24.04 and AlmaLinux 8/9.
# Installs PJSIP, WebRTC WebSocket support, TLS and SRTP dependencies.
# SIP.js is a browser-side JavaScript library and is NOT installed on the PBX.
set -Eeuo pipefail
trap 'echo "ERROR: installation failed at line $LINENO. Check the output above."; exit 1' ERR

ASTERISK_TARBALL="asterisk-22-current.tar.gz"
ASTERISK_URL="https://downloads.asterisk.org/pub/telephony/asterisk/${ASTERISK_TARBALL}"
SOURCE_ROOT="/usr/src"
BUILD_JOBS="${BUILD_JOBS:-$(nproc)}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root: sudo bash $0"
  exit 1
fi

if [[ ! -r /etc/os-release ]]; then
  echo "Cannot identify this Linux distribution."
  exit 1
fi
. /etc/os-release

echo "==> Detected: ${PRETTY_NAME:-$ID}"
case "${ID}" in
  ubuntu)
    if [[ "${VERSION_ID}" != "22.04" && "${VERSION_ID}" != "24.04" ]]; then
      echo "This script targets Ubuntu 22.04 and 24.04. Detected ${VERSION_ID}."
      exit 1
    fi
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y \
      build-essential wget curl git subversion ca-certificates \
      pkg-config autoconf automake libtool libtool-bin \
      libedit-dev libjansson-dev libsqlite3-dev uuid-dev libxml2-dev \
      libncurses-dev libssl-dev libcurl4-openssl-dev libnewt-dev \
      libspandsp-dev libspeex-dev libspeexdsp-dev libogg-dev \
      libvorbis-dev libasound2-dev portaudio19-dev unixodbc-dev \
      libpq-dev libxslt1-dev libsrtp2-dev libopus-dev libcap-dev \
      libsystemd-dev xmlstarlet bison flex python3 python3-dev \
      doxygen graphviz zlib1g-dev
    ;;
  almalinux)
    if [[ "${VERSION_ID%%.*}" != "8" && "${VERSION_ID%%.*}" != "9" ]]; then
      echo "This script targets AlmaLinux 8 and 9. Detected ${VERSION_ID}."
      exit 1
    fi
    dnf -y groupinstall "Development Tools"
    dnf install -y epel-release
    if [[ "${VERSION_ID%%.*}" == "9" ]]; then
      dnf config-manager --set-enabled crb || true
    else
      dnf config-manager --set-enabled powertools || true
    fi
    dnf install -y \
      wget curl git subversion ca-certificates pkgconf-pkg-config \
      autoconf automake libtool libedit-devel jansson-devel \
      sqlite-devel libuuid-devel libxml2-devel ncurses-devel \
      openssl-devel libcurl-devel newt-devel spandsp-devel \
      speex-devel speexdsp-devel libogg-devel libvorbis-devel \
      alsa-lib-devel portaudio-devel unixODBC-devel postgresql-devel \
      libxslt-devel libsrtp-devel opus-devel libcap-devel \
      systemd-devel xmlstarlet bison flex python3 python3-devel \
      doxygen graphviz zlib-devel
    ;;
  *)
    echo "Unsupported distribution: ${ID}. Supported: Ubuntu 22.04/24.04, AlmaLinux 8/9."
    exit 1
    ;;
esac

echo "==> Downloading Asterisk 22 source"
mkdir -p "${SOURCE_ROOT}"
cd "${SOURCE_ROOT}"
wget -O "${ASTERISK_TARBALL}" "${ASTERISK_URL}"
tar -xzf "${ASTERISK_TARBALL}"
AST_DIR="$(find "${SOURCE_ROOT}" -maxdepth 1 -type d -name 'asterisk-22.*' -printf '%T@ %p\n' | sort -nr | head -1 | cut -d' ' -f2-)"
if [[ -z "${AST_DIR}" || ! -d "${AST_DIR}" ]]; then
  echo "Could not locate extracted Asterisk 22 source directory."
  exit 1
fi
cd "${AST_DIR}"

echo "==> Installing Asterisk build prerequisites"
contrib/scripts/install_prereq install

echo "==> Configuring bundled PJProject/PJSIP"
./configure --with-pjproject-bundled --with-jansson-bundled

echo "==> Enabling WebRTC/PJSIP/SRTP modules when available"
# menuselect returns non-zero if a requested module is unavailable; capture and
# inspect the resulting module list below rather than silently claiming success.
menuselect/menuselect \
  --enable chan_pjsip \
  --enable res_pjsip \
  --enable res_pjsip_session \
  --enable res_pjsip_transport_websocket \
  --enable res_http_websocket \
  --enable res_crypto \
  --enable res_srtp \
  --enable res_rtp_asterisk \
  menuselect.makeopts || true

echo "==> Building Asterisk using ${BUILD_JOBS} jobs"
make -j"${BUILD_JOBS}"

echo "==> Installing Asterisk"
make install

# Install sample configuration only when no existing configuration is present.
if [[ ! -f /etc/asterisk/asterisk.conf ]]; then
  echo "==> Installing sample configuration"
  make samples
else
  echo "==> Existing /etc/asterisk/asterisk.conf found; preserving configuration."
fi

make config
ldconfig

echo "==> Creating the unprivileged Asterisk account"
getent group asterisk >/dev/null || groupadd --system asterisk
id asterisk >/dev/null 2>&1 || \
  useradd --system --home-dir /var/lib/asterisk --gid asterisk \
    --shell /sbin/nologin asterisk

install -d -o asterisk -g asterisk \
  /var/lib/asterisk /var/log/asterisk /var/spool/asterisk \
  /var/cache/asterisk /var/run/asterisk /etc/asterisk/keys

# Set the run user/group in asterisk.conf, preserving other settings.
if [[ -f /etc/asterisk/asterisk.conf ]]; then
  if grep -qE '^[;#]?[[:space:]]*runuser[[:space:]]*=' /etc/asterisk/asterisk.conf; then
    sed -i -E 's/^[;#]?[[:space:]]*runuser[[:space:]]*=.*/runuser = asterisk/' /etc/asterisk/asterisk.conf
  else
    printf '\nrunuser = asterisk\n' >> /etc/asterisk/asterisk.conf
  fi
  if grep -qE '^[;#]?[[:space:]]*rungroup[[:space:]]*=' /etc/asterisk/asterisk.conf; then
    sed -i -E 's/^[;#]?[[:space:]]*rungroup[[:space:]]*=.*/rungroup = asterisk/' /etc/asterisk/asterisk.conf
  else
    printf 'rungroup = asterisk\n' >> /etc/asterisk/asterisk.conf
  fi
fi

# Create a self-signed certificate for initial lab testing only.
# Replace it with a trusted certificate before production browser use.
if [[ ! -s /etc/asterisk/keys/asterisk.crt || ! -s /etc/asterisk/keys/asterisk.key ]]; then
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/asterisk/keys/asterisk.key \
    -out /etc/asterisk/keys/asterisk.crt \
    -subj "/CN=$(hostname -f 2>/dev/null || hostname)"
fi
chown asterisk:asterisk /etc/asterisk/keys/asterisk.crt /etc/asterisk/keys/asterisk.key
chmod 644 /etc/asterisk/keys/asterisk.crt
chmod 640 /etc/asterisk/keys/asterisk.key

# Enable HTTP/WSS listener. Review bind addresses and firewall before production.
cat > /etc/asterisk/http.conf <<'HTTP_CONF'
[general]
enabled=yes
bindaddr=0.0.0.0
bindport=8088
tlsenable=yes
tlsbindaddr=0.0.0.0:8089
tlscertfile=/etc/asterisk/keys/asterisk.crt
tlsprivatekey=/etc/asterisk/keys/asterisk.key
HTTP_CONF
chown asterisk:asterisk /etc/asterisk/http.conf

# Ensure service runs with the dedicated account where the packaged unit
# supports these environment variables.
if [[ -f /etc/default/asterisk ]]; then
  sed -i 's/^AST_USER=.*/AST_USER="asterisk"/; s/^AST_GROUP=.*/AST_GROUP="asterisk"/' /etc/default/asterisk
fi
if [[ -f /etc/sysconfig/asterisk ]]; then
  sed -i 's/^AST_USER=.*/AST_USER="asterisk"/; s/^AST_GROUP=.*/AST_GROUP="asterisk"/' /etc/sysconfig/asterisk
fi

chown -R asterisk:asterisk \
  /etc/asterisk /var/lib/asterisk /var/log/asterisk \
  /var/spool/asterisk /var/cache/asterisk /var/run/asterisk

systemctl daemon-reload
systemctl enable asterisk
systemctl restart asterisk
sleep 3

echo
echo "================ Asterisk installation check ================"
asterisk -V || true
asterisk -rx "core show version" || true
asterisk -rx "module show like chan_pjsip" || true
asterisk -rx "module show like websocket" || true
asterisk -rx "module show like srtp" || true
asterisk -rx "http show status" || true
echo "============================================================="
echo
echo "NOTE: SIP.js is a browser-side JavaScript library; it is not installed on Asterisk."
echo "NOTE: This script installs Opus development libraries, but codec_opus may require"
echo "      a separately obtained module compatible with this exact Asterisk release."
echo "      Check with: asterisk -rx 'module show like opus'"
echo "NOTE: Replace the self-signed TLS certificate before production WebRTC use."
echo "NOTE: Configure PJSIP endpoints, authentication, ACLs, NAT, RTP ranges and"
echo "      firewall restrictions before connecting phones or exposing SIP publicly."
echo
echo "Installation script finished."
