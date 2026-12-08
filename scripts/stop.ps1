param(
    [string]$Release = "skyrim-together",
    [string]$Namespace = "skyrimtogether"
)

helm uninstall $Release --namespace $Namespace
if ($LASTEXITCODE -ne 0) {
    Write-Error "Helm uninstall failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}
Write-Host "Release $Release removed. PVC data is preserved (StatefulSet volumeClaimTemplates)."
