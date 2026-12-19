$ErrorActionPreference='Stop'
$ns='dad-group-20'
$site='http://damas-dad-group-20-172.22.21.253.sslip.io'
kubectl -n $ns get pods -l 'app in (dama-final-api,dama-final-realtime,dama-final-web)' -o wide
kubectl -n $ns get pvc dama-final-sqlite
kubectl -n $ns get ingress dama-final-ingress
foreach($path in @('/api/health','/health')) {
  try { $r=Invoke-WebRequest -UseBasicParsing -Uri "$site$path" -TimeoutSec 12
        Write-Host "$path -> $($r.StatusCode)" }
  catch { Write-Host "ERRO em $path : $($_.Exception.Message)" }
}
Write-Host "Abrir no navegador: $site"
