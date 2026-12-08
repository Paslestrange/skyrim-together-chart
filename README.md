# skyrim-together

Helm chart for deploying a Skyrim Together Reborn dedicated server on Kubernetes. Runs on Windows (Rancher Desktop/WSL2), Linux (k3s, k8s), or any Kubernetes platform. The chart templates are platform-neutral; convenience scripts differ per OS.

## TL;DR

```shell
helm install skyrim-together skyrim-together-chart --namespace skyrimtogether --create-namespace
```

## Introduction

This chart deploys a Skyrim Together Reborn multiplayer server as a StatefulSet with persistent storage (PVC via `volumeClaimTemplates`). The server image (`tiltedphoques/st-reborn-server`) supports only ONE server instance per pod — multi-replica would conflict on the same game port.

Skyrim Together Reborn loads mods on each player's PC (Mod Organizer 2/Vortex), not on the server. The server's role is enforcement: validating players against a shared `loadorder.txt`. Players with differing mod lists are refused.

## Prerequisites

- Kubernetes cluster (k3s, Rancher Desktop, k8s, etc.)
- Helm 3 installed
- `kubectl` configured for your cluster

## Installing

The chart supports Windows PowerShell scripts and Linux shell scripts:

**Windows (Rancher Desktop/WSL):**
```powershell
./scripts/start.ps1     # helm install, warns if loadorder.txt missing
./scripts/status.ps1    # service/statefulset/pod/pvc status
./scripts/stop.ps1      # helm uninstall (PVC data preserved)
```

**Linux (k3s/k8s):**
```bash
./scripts/start.sh      # helm install, warns if loadorder.txt missing, normalizes CRLF→LF
./scripts/status.sh     # service/statefulset/pod/pvc status
./scripts/stop.sh       # helm uninstall (PVC data preserved)
```

Both script sets accept optional `release` and `namespace` arguments.

**Direct helm:**
```shell
helm install skyrim-together skyrim-together-chart --namespace skyrimtogether --create-namespace --set serverConfig.password=yourpassword --set serverConfig.announceServer=true --wait --timeout 5m
```

## Charts Details

### StatefulSet

- **Name:** `skyrim-together`
- **Replicas:** 1 (single server instance only)
- **ServiceName:** `skyrim-together` (matches chart fullname)
- **PVC:** `server-data-skyrim-together-0` (2Gi, ReadWriteOnce, local-path storage class)
- **Volume mounts:**
  - `/server/st-server` → server runtime data dir (bound to PVC)
  - `/st-server/logs` → server runtime logs (persistent across restarts)
  - `/st-server/config` → ConfigMap overlay (server actually reads config from this path)
  - `/server/config` → ConfigMap (legacy mount path, server binary ignores this)
  - `/server/password` → password Secret (conditional on `serverConfig.password`)

### ConfigMap

- **Name:** `skyrim-together-server-ini`
- **Content:** Renders `STServer.ini` with server settings (sServerName, uPort, uMaxPlayerCount, bAnnounceServer, bPremiumMode, mod policy flags, sLoadOrderPath)

### Secret

- **Name:** `skyrim-together-server-password`
- **Created:** Only when `serverConfig.password` is set (empty password = no Secret)
- **Mutually exclusive:** Password and `announceServer` cannot both be false/true — the chart fails if password is set with `announceServer=false`

### Service

- **Name:** `skyrim-together`
- **Type:** NodePort
- **Ports:** UDP + TCP on `port` (default 10578, nodePort 30578/30579 configurable via `service.nodePort` and `service.tcpNodePort`)
- **Selector:** Standard label selectors (`app.kubernetes.io/name`, `app.kubernetes.io/instance`)

## Values

| Parameter | Type | Default | Description |
|-----------|-------|---------|-------------|
| `replicaCount` | int | `1` | Number of server instances (single-server image constraint) |
| `image.repository` | string | `"tiltedphoques/st-reborn-server"` | Server image repository |
| `image.tag` | string | `"latest"` | Image tag (pin for reproducibility) |
| `image.pullPolicy` | string | `"IfNotPresent"` | Image pull policy |
| `port` | int | `10578` | Game port (UDP/TCP, drives container + service ports) |
| `service.type` | string | `"NodePort"` | Service type |
| `service.nodePort` | int | `30578` | UDP nodePort |
| `service.tcpNodePort` | int | `30579` | TCP nodePort |
| `resources.requests` | map | `{cpu: "1", memory: "4Gi"}` | Resource requests |
| `resources.limits` | map | `{cpu: "4", memory: "12Gi"}` | Resource limits |
| `persistence.enabled` | bool | `true` | Enable persistence (PVC via StatefulSet volumeClaimTemplates) |
| `persistence.accessMode` | string | `"ReadWriteOnce"` | PVC access mode |
| `persistence.size` | string | `"2Gi"` | PVC size |
| `persistence.containerPath` | string | `"/server"` | Container path where server runtime data is bound to PVC |
| `serverConfig.serverName` | string | `"Local Skyrim Together Server"` | Server name shown in public server list |
| `serverConfig.gamePort` | int | `10578` | Game port (STServer.ini uPort) |
| `serverConfig.maxPlayers` | int | `8` | Maximum players (uMaxPlayerCount) |
| `serverConfig.password` | string | `""` | Server password (empty = anyone can join; Secret created only when set) |
| `serverConfig.announceServer` | bool | `false` | List server on public server list (false = private server) |
| `serverConfig.premiumMode` | bool | `true` | Server tick rate: 60 updates/sec (true) vs 30 (false) |
| `containerSecurityContext.runAsNonRoot` | bool | `false` | Run container as non-root ( Skyrim Together server requires root) |
| `containerSecurityContext.privileged` | bool | `false` | Privileged container (default false) |
| `livenessProbe.enabled` | bool | `true` | Enable liveness probe |
| `livenessProbe.initialDelaySeconds` | int | `120` | Liveness probe initial delay |
| `livenessProbe.periodSeconds` | int | `30` | Liveness probe period |
| `livenessProbe.timeoutSeconds` | int | `5` | Liveness probe timeout |
| `livenessProbe.failureThreshold` | int | `3` | Liveness probe failure threshold |
| `readinessProbe.enabled` | bool | `true` | Enable readiness probe |
| `readinessProbe.initialDelaySeconds` | int | `60` | Readiness probe initial delay |
| `readinessProbe.periodSeconds` | int | `15` | Readiness probe period |
| `readinessProbe.timeoutSeconds` | int | `5` | Readiness probe timeout |
| `readinessProbe.failureThreshold` | int | `3` | Readiness probe failure threshold |
| `startupProbe.enabled` | bool | `true` | Enable startup probe |
| `startupProbe.initialDelaySeconds` | int | `30` | Startup probe initial delay |
| `startupProbe.periodSeconds` | int | `10` | Startup probe period |
| `startupProbe.timeoutSeconds` | int | `5` | Startup probe timeout |
| `startupProbe.failureThreshold` | int | `12` | Startup probe failure threshold |
| `terminationGracePeriodSeconds` | int | `60` | Pod termination grace period (players disconnect cleanly) |
| `nodeSelector` | map | `{}` | Node selector labels |
| `tolerations` | array | `[]` | Tolerations |
| `modPolicy.enableModCheck` | bool | `false` | Enable mod check (bEnableModCheck) — server validates players against loadorder.txt |
| `modPolicy.allowSKSE` | bool | `true` | Allow players using SKSE (bAllowSKSE) |
| `modPolicy.allowMO2` | bool | `true` | Allow players using Mod Organizer 2 (bAllowMO2) |
| `modPolicy.loadorderPath` | string | `"loadorder.txt"` | Filename server reads for mod validation (renders as sLoadOrderPath) |

## Configuration Highlights

- **Password:** Set `serverConfig.password` to protect the server. Password and `announceServer` are mutually exclusive — the chart fails if `announceServer=false` when password is set.
- **Probes:** TCP connect probes (`exec 3<>/dev/tcp/127.0.0.1/<port>`) check server health on any Linux container (verified `/bin/sh` is dash/bash-compatible). Tune via `startupProbe`, `livenessProbe`, `readinessProbe`.
- **Graceful shutdown:** `terminationGracePeriodSeconds` allows players to disconnect cleanly during upgrades.

## Persistence

Persistence is via Kubernetes PVC (StatefulSet `volumeClaimTemplates`), not hostPath. The server writes runtime logs to `/st-server/logs/`; the chart binds that dir to the PVC at `/st-server/logs/`. Runtime data survives pod restarts.

**Verified:** Pod restart test confirmed logs persist across restart (both old deployment startup entries and new restart startup entries remain in `STServerOut.log`).

## Mod Policy (shared load order)

Mods are NOT installed on the server — Skyrim Together Reborn loads mods only on each player's PC (Mod Organizer 2/Vortex). The server's role is enforcement:

1. Every player installs the same mod list on their PC
2. Server validates players against shared `loadorder.txt`
3. Players with differing mod lists are refused

**loadorder.txt requirements:**
- Must use LF line endings (Windows CRLF breaks mod check on Linux nodes)
- Linux scripts (`start.sh`) normalize CRLF→LF via `sed`
- User must provide `loadorder.txt` in `data/loadorder.txt` for mod check to function
- Server will refuse players whose mod list differs or stop if Mod Check is on with no loadorder.txt

**Official recommendation:** NOT installing extra mods for best experience. Graphics mods are the common safe exception.

## Caveats

- **Single-server constraint:** `tiltedphoques/st-reborn-server` supports only ONE server instance (single-port, single-party) — multi-replica would conflict on port 10578. Keep `replicaCount: 1`.
- **PVC persistence:** Runtime logs persist across pod restarts via PVC binding to `/st-server/logs/`. Server binary runtime data dir (`/st-server`) is bound to PVC at `/server/st-server`.
- **loadorder.txt:** Must use LF line endings. Windows CRLF breaks mod check on Linux nodes. Linux scripts normalize CRLF→LF automatically.

## Uninstalling

```shell
helm uninstall skyrim-together --namespace skyrimtogether
```

PVC data is preserved (StatefulSet `volumeClaimTemplates`). To delete PVC data entirely, delete the PVC manually after uninstall.

---

*Chart version: 0.1.0*  
*App version: 1.0.0*  
*Server image: tiltedphoques/st-reborn-server*