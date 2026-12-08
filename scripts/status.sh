#!/bin/sh
set -e

RELEASE="skyrim-together"
NAMESPACE="skyrimtogether"
[ -n "$1" ] && RELEASE="$1"
[ -n "$2" ] && NAMESPACE="$2"

echo "== Service =="
kubectl get svc "$RELEASE" -n "$NAMESPACE"
echo "== StatefulSet =="
kubectl get statefulset "$RELEASE" -n "$NAMESPACE"
echo "== Pods =="
kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/instance="$RELEASE"
echo "== PVC (persistent data) =="
kubectl get pvc -n "$NAMESPACE"