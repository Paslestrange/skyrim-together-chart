#!/bin/sh
set -e

RELEASE="skyrim-together"
NAMESPACE="skyrimtogether"
[ -n "$1" ] && RELEASE="$1"
[ -n "$2" ] && NAMESPACE="$2"

helm uninstall "$RELEASE" --namespace "$NAMESPACE"
echo "Release $RELEASE removed. PVC data is preserved (StatefulSet volumeClaimTemplates)."