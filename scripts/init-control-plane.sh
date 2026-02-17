#!/bin/bash
# Initialize Kubernetes Control Plane
# Run ONLY on the control-plane (master) node

set -e

echo "=== Initializing Kubernetes Control Plane ==="
sudo kubeadm init --pod-network-cidr=192.168.0.0/16 --kubernetes-version=stable-1.30

echo "=== Configuring kubectl ==="
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

echo "=== Installing Calico CNI ==="
kubectl apply -f https://clouda-labs-assets.s3.us-west-2.amazonaws.com/k8s-common/1.30/scripts/calico.yaml

echo "=== Waiting for nodes to be ready ==="
kubectl wait --for=condition=Ready nodes --all --timeout=300s

echo "=== Control Plane initialized successfully ==="
echo ""
echo "To join worker nodes, run the kubeadm join command shown above on each worker."
