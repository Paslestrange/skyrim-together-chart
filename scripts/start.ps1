param(
    [string]$Release = "skyrim-together",
    [string]$Namespace = "skyrimtogether"
)

$ErrorActionPreference = "Stop"
$chartDir = Split-Path -Parent $PSScriptRoot
$dataDir = Join-Path $chartDir "data"
if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir | Out-Null }

# Mod check requires loadorder.txt in the server Data folder (the hostPath data folder).
$loadorder = Join-Path $dataDir "loadorder.txt"
if (-not (Test-Path $loadorder)) {
    Write-Warning "No loadorder.txt in $dataDir. With bEnableModCheck = true the server may stop after starting. Copy a loadorder.txt (LF line endings) into $dataDir before starting."
    # Copy the chart's loadorder template into the data folder if one exists.
    $template = Join-Path $chartDir "data\loadorder.txt"
    if (Test-Path $template) {
        Copy-Item $template $loadorder -Force
        Write-Host "Copied loadorder.txt template into $dataDir."
    }
}

# Persistence is via a Kubernetes PVC (StatefulSet volumeClaimTemplates), not hostPath.
# The server's runtime data dir (/st-server) is bound to the PVC at /server/st-server.
# No hostPath conversion needed — PVC is cluster-aware and survives pod restarts.

helm upgrade --install $Release $chartDir `
    --namespace $Namespace `
    --create-namespace `
    --wait --timeout 10m

if ($LASTEXITCODE -ne 0) {
    Write-Error "Helm install failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

Write-Host "Server deployed. Data persisted at: $dataDir"
kubectl get pods -n $Namespace -l app.kubernetes.io/instance=$Release

