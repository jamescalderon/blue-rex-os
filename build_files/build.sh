#!/bin/bash
set -ouex pipefail

###################################################################################

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

# this installs a package from fedora repos
# dnf5 install -y tmux 

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

#### Example for enabling a System Unit File

# systemctl enable podman.socket
###################################################################################

# Variables for general use
    ARCH=$(uname -m)
    echo "ARCHITECTURE = $ARCH"

    RELEASE="$(rpm -E %fedora)"
    echo "RELEASE = $RELEASE"

# Function to safely install packages with --skip-unavailable flag
safeInstall() {
    dnf5 -y install --skip-unavailable "$@"
}

### DIRECT REPO INSTALLS

# RPM Fusion repos (free and nonfree)
    dnf5 -y install \
        https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${RELEASE}.noarch.rpm \
        https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${RELEASE}.noarch.rpm

# vscode repo
    curl -o /etc/yum.repos.d/vscode.repo "https://packages.microsoft.com/yumrepos/vscode/config.repo"

# virtio-win repo
    curl -o /etc/yum.repos.d/virtio-win.repo "https://fedorapeople.org/groups/virt/virtio-win/virtio-win.repo"

# NVIDIA Container Toolkit
    curl -s -L https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo | \
    tee /etc/yum.repos.d/nvidia-container-toolkit.repo    

# ENABLE THE COPR REPOS:
    dnf5 -y copr enable refi64/webapp-manager

### Install Packages

# Misc Utilities
    safeInstall \
        screen \
        stow \
        gparted \
        gnome-shell-extension-manager

# Cockpit and System Tools
    safeInstall \
        cockpit \
        cockpit-podman \
        cockpit-machines \
        cockpit-storaged \
        cockpit-networkmanager \
        cockpit-system \
        cockpit-selinux \
        cockpit-ostree \
        cockpit-logs \
        cockpit-kdump \
        cockpit-sosreport
        # cockpit-packagekit \

# Development Tools
    safeInstall \
        code \
        code-insiders

# Media & Recording
    safeInstall \
        ffmpeg-free \
        libva-utils \
        obs-studio \
        obs-studio-plugin-pwvideo 

# Apps
    safeInstall \
        firefox \
        thunderbird \
        webapp-manager \
        chromium 

# Firefox PWA (not available in repos, so we install it directly from the RPM)
    curl -Lo /tmp/firefoxpwa.rpm https://github.com/filips123/PWAsForFirefox/releases/download/v2.18.0/firefoxpwa-2.18.0-1.x86_64.rpm
    dnf5 -y install /tmp/firefoxpwa.rpm

# Fonts
    safeInstall \
        jetbrains-mono-fonts \
        mscore-fonts

# VM/Virtualization Packages
    safeInstall \
        spice-vdagent \
        qemu-guest-agent \
        virtio-win \
        virtiofsd

# X-Plane 12 related packages
    safeInstall \
        freeglut \
        openal-soft \
        libcurl \
        libcurl-devel \
        switcheroo-control \
        gtk3 \
        libglvnd-glx

# Install elgato4k-linux from release tarball -  Using pre-built binary
    safeInstall libusb1

    # Get the latest release URL from GitHub API
    #ELGATO_LATEST_URL=$(curl -s https://api.github.com/repos/13bm/elgato4k-linux/releases/latest | grep "browser_download_url.*x86_64-linux.tar.gz" | cut -d '"' -f 4)
    ELGATO_LATEST_URL=$(
  curl --fail --silent --show-error --location \
    -H "Accept: application/vnd.github+json" \
    https://api.github.com/repos/13bm/elgato4k-linux/releases/latest |
  python3 -c 'import json, sys; data = json.load(sys.stdin); print(next(asset["browser_download_url"] for asset in data["assets"] if asset["name"].endswith("x86_64-linux.tar.gz")))'
) || {
  echo "Could not find an x86_64 Elgato Linux release asset"
  exit 1
}
    curl -Lo /tmp/elgato4k-linux.tar.gz "$ELGATO_LATEST_URL"

    # curl -Lo /tmp/elgato4k-linux.tar.gz https://github.com/13bm/elgato4k-linux/releases/download/v0.2.2/elgato4k-linux-v0.2.2-x86_64-linux.tar.gz
    tar -xzf /tmp/elgato4k-linux.tar.gz -C /tmp

    # Direct binary installation to /usr/bin (not /usr/local/bin) for atomic/immutable systems - using both file names due do doc changes
    cp /tmp/elgato4k-linux /usr/bin/elgato4k-linux
    chmod +x /usr/bin/elgato4k-linux

    cp /tmp/elgato4k-linux /usr/bin/elgato4k
    chmod +x /usr/bin/elgato4k

# NVIDIA Container Toolkit
    # dnf5 -y install nvidia-container-toolkit 

# Configure Docker to Use NVIDIA Runtime
# tee /etc/docker/daemon.json <<EOF
# {
#     "default-runtime": "nvidia",
#     "runtimes": {
#         "nvidia": {
#             "path": "nvidia-container-runtime",
#             "runtimeArgs": []
#         }
#     }
# }
# EOF   

# Final Cleanup
    rm -f /tmp/firefoxpwa.rpm
    rm -f /tmp/elgato4k-linux.tar.gz /tmp/elgato4k-linux /tmp/LOW_CONFIDENCE_COMMANDS.md /tmp/README.md
    
    # Disable COPRs so they don't end up enabled on the final image:
    dnf5 -y copr disable refi64/webapp-manager





    
