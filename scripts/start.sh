#!/bin/sh
set -e

# Defaults mirror scripts/start.ps1
RELEASE="skyrim-together"
NAMESPACE="skyrimtogether"

# Allow override via arguments or env vars
[ -n "$1" ] && RELEASE="$1"
[ -n "$2" ] && NAMESPACE="$2"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CHART_DIR="$SCRIPT_DIR/.."
DATA_DIR="$CHART_DIR/data"
[ -d "$DATA_DIR" ] || mkdir -p "$DATA_DIR"

# Mod check requires loadorder.txt with LF line endings.
# Windows CRLF breaks the mod check on Linux nodes, so normalize CRLF -> LF here.
LOADORDER="$DATA_DIR/loadorder.txt"
if [ ! -f "$LOADORDER" ]; then
    echo "WARNING: no loadorder.txt in $DATA_DIR. With enableModCheck=true the server may stop after starting."
    TEMPLATE="$CHART_DIR/data/loadorder.txt"
    if [ -f "$TEMPLATE" ]; then
        # Normalize CRLF to LF so the mod check works on Linux hosts too.
        sed 's/\r$//' "$TEMPLATE" > "$LOADORDER"
        echo "Copied and normalized loadorder.txt into $DATA_DIR."
    fi
fi

# Persistence is via a Kubernetes PVC (StatefulSet volumeClaimTemplates), not hostPath.
helm upgrade --install "$RELEASE" "$CHART_DIR" \
    --namespace "$NAMESPACE" \
    --create-namespace \
    --wait --timeout 10m

kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/instance="$RELEASE"
echo "Server deployed. Data persisted via PVC (StatefulSet volumeClaimTemplates)."