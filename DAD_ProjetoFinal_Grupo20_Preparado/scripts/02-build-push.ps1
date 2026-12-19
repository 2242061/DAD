# Executar da pasta principal com VPN e Docker Desktop ligados.
# Nunca remove/modifica os deployments R1/R2/R3 antigos.
param([string]$Tag='v1')
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$reg='registry-172.22.21.115.sslip.io/dad-group-20'
foreach($part in @(@{Name='api'; Dir='backend'},@{Name='realtime'; Dir='realtime'},@{Name='web'; Dir='frontend'})) {
  $name=$part.Name; $dir=$part.Dir; $image="$reg/dama-final-${name}:$Tag"
  Write-Host "A construir $dir -> $image"
  docker build --tag $image "./$dir"
  if ($LASTEXITCODE -ne 0) { throw "Docker build falhou: $dir" }
  docker push $image
  if ($LASTEXITCODE -ne 0) { throw "Docker push falhou: $image" }
}
Write-Host '3 imagens enviadas. Confirmar digest sha256 em cada push.'
