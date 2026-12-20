#!/usr/bin/env bash
#
# Single-node Kubernetes (kubeadm) installer for Amazon Linux 2023
# Control-plane + worker on the same node. Runtime: containerd. CNI: Flannel.
#
# Usage:  bash install-k8s.sh
#
set -Eeuo pipefail

# ----------------------------- Configuration ---------------------------------
K8S_MINOR="${K8S_MINOR:-v1.37}"          # Kubernetes minor version repo (change if you want another)
POD_CIDR="${POD_CIDR:-10.244.0.0/16}"    # Flannel default. Must NOT overlap your VPC CIDR.
FLANNEL_URL="https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml"
# -----------------------------------------------------------------------------

log() { echo -e "\n\033[1;32m==> $*\033[0m"; }
err() { echo -e "\n\033[1;31mERROR: $*\033[0m" >&2; }
trap 'err "Script failed at line $LINENO"' ERR

# Re-run with sudo if not root
if [[ $EUID -ne 0 ]]; then
  exec sudo -E bash "$0" "$@"
fi

# The normal user who should get kubectl access (ec2-user when run via sudo)
TARGET_USER="${SUDO_USER:-ec2-user}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

# ------------------------------ Pre-checks -----------------------------------
log "Checking system resources"
CPUS=$(nproc)
MEM_MB=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
echo "CPUs: $CPUS | Memory: ${MEM_MB} MB"
if (( CPUS < 2 )); then err "kubeadm needs at least 2 CPUs"; exit 1; fi
if (( MEM_MB < 1700 )); then err "kubeadm needs at least ~1.7 GB RAM"; exit 1; fi

# ------------------------------ System prep ----------------------------------
log "Updating system packages"
dnf -y update

log "Installing base dependencies"
dnf -y install conntrack-tools iproute-tc socat ebtables ethtool git tar wget bash-completion

log "Disabling swap"
swapoff -a || true
sed -i '/\sswap\s/ s/^/#/' /etc/fstab || true

log "Loading kernel modules (overlay, br_netfilter)"
cat >/etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

log "Applying sysctl settings"
cat >/etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system >/dev/null

# ------------------------------ containerd -----------------------------------
log "Installing containerd"
dnf -y install containerd

log "Configuring containerd (systemd cgroup driver)"
mkdir -p /etc/containerd
containerd config default >/etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

systemctl daemon-reload
systemctl enable --now containerd
systemctl restart containerd

# ------------------------------ Kubernetes -----------------------------------
log "Adding Kubernetes ${K8S_MINOR} repository"
cat >/etc/yum.repos.d/kubernetes.repo <<EOF
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/rpm/repodata/repomd.xml.key
exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni
EOF

log "Installing kubelet, kubeadm, kubectl"
dnf -y install kubelet kubeadm kubectl --setopt=disable_excludes=kubernetes
systemctl enable --now kubelet

# ------------------------------ Cluster init ---------------------------------
if [[ -f /etc/kubernetes/admin.conf ]]; then
  log "Cluster already initialised (/etc/kubernetes/admin.conf exists), skipping kubeadm init"
else
  log "Pulling control-plane images"
  kubeadm config images pull

  log "Running kubeadm init"
  kubeadm init --pod-network-cidr="${POD_CIDR}"
fi

log "Configuring kubectl for root and ${TARGET_USER}"
mkdir -p /root/.kube
cp -f /etc/kubernetes/admin.conf /root/.kube/config

mkdir -p "${TARGET_HOME}/.kube"
cp -f /etc/kubernetes/admin.conf "${TARGET_HOME}/.kube/config"
chown -R "${TARGET_USER}:${TARGET_USER}" "${TARGET_HOME}/.kube"

export KUBECONFIG=/etc/kubernetes/admin.conf

# ------------------------------ CNI (Flannel) --------------------------------
log "Installing Flannel CNI"
kubectl apply -f "${FLANNEL_URL}"

# ----------------------- Allow workloads on control-plane --------------------
log "Removing control-plane taint so pods can run on this node"
kubectl taint nodes --all node-role.kubernetes.io/control-plane- || true

# ------------------------------ Wait for ready -------------------------------
log "Waiting for the node to become Ready (up to 5 min)"
kubectl wait --for=condition=Ready node --all --timeout=300s

log "Waiting for system pods to be Ready (up to 5 min)"
kubectl wait --for=condition=Ready pod --all -n kube-system --timeout=300s || true

# ------------------------------ Quality of life ------------------------------
log "Adding kubectl alias and completion for ${TARGET_USER}"
BASHRC="${TARGET_HOME}/.bashrc"
if ! grep -q "# k8s-practice" "$BASHRC" 2>/dev/null; then
  cat >>"$BASHRC" <<'EOF'

# k8s-practice
source <(kubectl completion bash)
alias k=kubectl
complete -o default -F __start_kubectl k
EOF
  chown "${TARGET_USER}:${TARGET_USER}" "$BASHRC"
fi

# ------------------------------ Summary --------------------------------------
log "Done! Cluster status:"
kubectl get nodes -o wide
echo
kubectl get pods -A
echo
echo -e "\033[1;32mKubernetes is ready.\033[0m"
echo "Run 'source ~/.bashrc' (or log out and in) to enable the 'k' alias and completion."