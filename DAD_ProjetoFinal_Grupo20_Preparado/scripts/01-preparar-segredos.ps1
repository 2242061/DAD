# Execute na pasta principal. Não partilhe este ficheiro de segredos.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'deploy'
$target = Join-Path $folder '.env.secrets'
if (Test-Path $target) { throw 'Já existe deploy/.env.secrets. Não regenerar segredos em produção; manter a APP_KEY.' }
function NovaChave {
  $data = New-Object byte[] 32
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  try { $rng.GetBytes($data) } finally { $rng.Dispose() }
  return $data
}
$key = [Convert]::ToBase64String((NovaChave))
$shared = [BitConverter]::ToString((NovaChave)).Replace('-', '').ToLowerInvariant()
$pass = Read-Host 'Define uma password de demonstracao (minimo 8 caracteres; nao a divulgues no repositorio)'
if ($pass.Length -lt 8 -or $pass.Contains('=') -or $pass -cmatch '[^\x20-\x7E]') { throw 'Password invalida; usar pelo menos 8 caracteres, sem = ou nova linha.' }
@("APP_KEY=base64:$key", "REALTIME_SECRET=$shared", "DEMO_PASSWORD=$pass") | Set-Content -Path $target -Encoding ascii
Write-Host 'Segredos gerados localmente em deploy/.env.secrets (NAO enviar).'
Write-Host 'Para os criar no Kubernetes:'
Write-Host 'kubectl -n dad-group-20 create secret generic dama-final-secrets --from-env-file=deploy/.env.secrets --dry-run=client -o yaml | kubectl -n dad-group-20 apply -f -'
