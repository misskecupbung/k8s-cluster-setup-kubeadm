# Kubernetes Cluster Setup with kubeadm

This guide covers setting up a Kubernetes cluster from scratch using kubeadm on Ubuntu.

## Prerequisites

- Ubuntu 20.04/22.04/24.04 LTS
- Minimum 2 GB RAM per node
- 2 CPUs for control plane
- Network connectivity between all nodes

## Installation Steps

### 1. Prepare All Nodes (Control Plane & Workers)

```bash
# Update packages
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl software-properties-common gnupg lsb-release

# Load required kernel modules
sudo modprobe overlay
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

# Configure sysctl parameters
cat <<EOF | sudo tee /etc/sysctl.d/99-kubernetes-cri.conf
net.bridge.bridge-nf-call-iptables  = 1
net.ipv4.ip_forward                 = 1
net.bridge.bridge-nf-call-ip6tables = 1
EOF

sudo sysctl --system
```

### 2. Install containerd

```bash
# Add Docker's GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Set up repository
echo \
  "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install containerd
sudo apt-get update
sudo apt-get install -y containerd.io=1.7.19-1

# Configure systemd cgroup driver
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl restart containerd
```

### 3. Install Kubernetes Components

```bash
# Add Kubernetes GPG key
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

# Add Kubernetes repository
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list

# Install packages
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl

# Hold packages to prevent auto-updates
sudo apt-mark hold kubelet kubeadm kubectl
```

### 4. Initialize Control Plane (Master Node Only)

```bash
sudo kubeadm init --pod-network-cidr=192.168.0.0/16 --kubernetes-version=stable-1.30
```

### 5. Configure kubectl

```bash
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

### 6. Install CNI (Calico)

```bash
# Apply from local file
kubectl apply -f calico.yaml

# Wait for nodes to be ready
watch kubectl get nodes
```

### 7. Join Worker Nodes

Run this command on worker nodes (output from kubeadm init):

```bash
sudo kubeadm join <control-plane-ip>:6443 --token <token> \
    --discovery-token-ca-cert-hash sha256:<hash>
```

## Verification

```bash
# Check cluster status
kubectl get nodes
kubectl get componentstatuses
kubectl get pods --all-namespaces
```

## Copy kubeconfig to Local Machine

```bash
mkdir .kube
scp -o "ForwardAgent yes" control-plane:.kube/config .kube/config
```

## Troubleshooting

### Check kubelet logs
```bash
journalctl -u kubelet
```

### Check certificate expiration
```bash
grep "client-cert" ~/.kube/config | \
  sed 's/\(.*client-certificate-data: \)\(.*\)/\2/' | \
  base64 --decode > cert.pem
openssl x509 -in cert.pem -text -noout
```

## References

- [Kubernetes Official Docs](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/)
- [Calico CNI](https://docs.projectcalico.org/)
