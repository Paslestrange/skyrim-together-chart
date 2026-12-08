param(
    [string]$Release = "skyrim-together",
    [string]$Namespace = "skyrimtogether"
)

$chartDir = Split-Path -Parent $PSScriptRoot
$dataDir = Join-Path $chartDir "data"

Write-Host "== Service =="
kubectl get svc $Release -n $Namespace
Write-Host "== StatefulSet =="
kubectl get statefulset $Release -n $Namespace
Write-Host "== Pods =="
kubectl get pods -n $Namespace -l app.kubernetes.io/instance=$Release
Write-Host "== PVC (persistent data) =="
kubectl get pvc -n $Namespace | Select-Object Name, Status, Age
