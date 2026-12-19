# Plataforma de Damas Portuguesas — DAD, Grupo 20 (projeto final)

Este projeto junta o **backend Laravel**, o **servidor Node.js/Socket.IO**, o **frontend Vue** e uma proposta de publicação separada no Kubernetes da ESTG.
As três aplicações funcionam sob **um único hostname**, que encaminha `/api` e `/sanctum` para o Laravel, `/socket.io` para Node.js e `/` para Vue.

## Estado real

- O arquivo foi preparado e verificado estaticamente; **NÃO foi publicado nem testado no cluster pela assistência**.
- O código inicial continha testes automatizados para jogos, carteira, torneios e autenticação. É obrigatório repeti-los antes de declarar aprovação.
- A implantação atual de R1/R2/R3 do trabalho intermédio **não é alterada por estes manifests**: os novos serviços são `dama-final-*`.
- **Persistência é requisito obrigatório**. O recurso `emptyDir` não cumpre o requisito para a base de dados final.

## 1. Preparação (Windows, Visual Studio Code)

Na pasta principal do projeto:

```powershell
docker info
kubectl -n dad-group-20 get pods
kubectl get storageclass
```

Confirma que tens VPN da ESTG e Docker Desktop ativos. Verifica a classe de armazenamento:
- `longhorn`: persistente, mas em novembro apresentou erros `FailedMount` no nó ESTG.
- `local-path`: alternativa persistente num nó, **só se a classe estiver disponível e autorizada**. Não tolera perda do nó.

**Escolhe uma só classe antes de criar o PVC**. O ficheiro `deploy/01-volume-longhorn.yaml` usa Longhorn. Em alternativa aplica `deploy/01-volume-local-path.yaml`. Não podes mudar `storageClassName` de um PVC criado; nunca apagues um PVC com dados sem cópia de segurança.

## 2. Credenciais

```powershell
.\scripts\01-preparar-segredos.ps1
kubectl -n dad-group-20 create secret generic dama-final-secrets --from-env-file=deploy/.env.secrets --dry-run=client -o yaml | kubectl -n dad-group-20 apply -f -
```

Conserva o ficheiro `deploy/.env.secrets` apenas localmente. **NUNCA o envies no repositório**, nem alteres `APP_KEY` após teres dados cifrados. A mesma `REALTIME_SECRET` é utilizada pelo backend e pelo Node.

## 3. Construção e envio de imagens

```powershell
.\scripts\02-build-push.ps1
```

Este script cria e envia:
- `registry-172.22.21.115.sslip.io/dad-group-20/dama-final-api:v1`
- `registry-172.22.21.115.sslip.io/dad-group-20/dama-final-realtime:v1`
- `registry-172.22.21.115.sslip.io/dad-group-20/dama-final-web:v1`

Se o registry estiver configurado para HTTP/certificado interno, utiliza APENAS a configuração autorizada pela ESTG no Docker Desktop. Não desatives a verificação TLS globalmente.

## 4. Publicação segura — sem apagar a versão intermédia

```powershell
# Executar apenas uma destas opções de PVC:
kubectl apply -f deploy/01-volume-longhorn.yaml
# ou: kubectl apply -f deploy/01-volume-local-path.yaml

kubectl -n dad-group-20 get pvc dama-final-sqlite
kubectl apply -f deploy/03-realtime.yaml
kubectl apply -f deploy/02-api.yaml
kubectl apply -f deploy/04-web.yaml
kubectl apply -f deploy/05-ingress.yaml

kubectl -n dad-group-20 rollout status deployment/dama-final-api --timeout=180s
kubectl -n dad-group-20 rollout status deployment/dama-final-realtime --timeout=180s
kubectl -n dad-group-20 rollout status deployment/dama-final-web --timeout=180s
.\scripts\03-verificar.ps1
```

URL previsto: **http://damas-dad-group-20-172.22.21.253.sslip.io** (necessita de VPN fora da ESTG). A disponibilidade está pendente de publicação real.

**Se os Pods bloquearem em `ContainerCreating`**: `kubectl -n dad-group-20 describe pods -l app=dama-final-api`. Em erros `FailedMount` do Longhorn, contactar administração da ESTG. Não reiniciar repetidamente nem apagar o PVC antigo. `emptyDir` está incluído apenas como diagnóstico temporário, nunca para entrega final.

## 5. Inicializar dados de demonstração

O `initContainer` executa `php artisan migrate --force` e cria as tabelas numa SQLite nova. Após o backend ficar `Running`, cria 12 contas fictícias e um torneio de demonstração:

```powershell
kubectl -n dad-group-20 exec deployment/dama-final-api -c api -- php artisan db:seed --class=DeliveryDemoSeeder --force
```

Contas: `jogador01@example.test` até `jogador12@example.test`. A palavra-passe é o valor privado de `DEMO_PASSWORD` gerado no passo 2. Todas são jogadores; para criar um administrador usa o comando interativo:

```powershell
kubectl -n dad-group-20 exec -it deployment/dama-final-api -c api -- php artisan app:create-admin admin.grupo20@example.test --name="Admin Grupo 20"
```

Para veres rankings com histórico real, completa uma partida competitiva e pelo menos um torneio pela interface. Os resultados NÃO são inventados pelo seeder.

## 6. Testes (guardar capturas)

```powershell
# Backend (Docker local/ambiente PHP com extensões e dependências):
cd backend
php artisan test
cd ..
# Node.js (após npm ci em realtime):
cd realtime
npm test
cd ..
# Vue (após npm ci em frontend):
cd frontend
npm run type-check
npm run build
npm run smoke:websocket -- http://damas-dad-group-20-172.22.21.253.sslip.io
cd ..
```

Saúde da API: `/api/health` devolve `{"status":"ok","service":"api","database":"connected"}`. O WebSocket expõe `/health` internamente, enquanto o teste Socket.IO liga a `/socket.io` e espera `server:ready`. Uma sala online exige ticket autenticado; confirmar jogadas com **dois navegadores/perfis diferentes**.

Carteira: o gateway externo é **simulado**, não movimenta dinheiro real. Testar depósitos/levantamentos de 1–99 EUR, respostas 201/422 e comissão de 10% sem partilhar referências privadas. Em 404/503, não registar pagamento como concluído.

Ver lista detalhada: `scripts/04-instrucoes-capturas.txt`.

## 7. Cuidados de produção

- **Não reconfigurar o R1 antigo** nem aplicar `r1-temporario.json` a esta aplicação final.
- O hostname usa **HTTP** fornecido pela intranet. Não introduzir credenciais pessoais ou informações reais nesse endereço sem HTTPS.
- Persistência SQLite numa réplica (`Recreate`) é apropriada à demonstração, mas limita escalabilidade; para produção real utilizar uma BD externa gerida.
- `schedule:work` corre num sidecar no mesmo Pod, para os relógios, torneios e prazos continuarem a ser processados.
- Antes da entrega eliminar dados pessoais/reais, excluir `.env`, ficheiros SQLite e `vendor/node_modules` do código-fonte, confirmar `php artisan test` e anexar capturas reais.

## 8. Entrega

- Código completo (`backend/`, `frontend/`, `realtime/`, `deploy/`, `scripts/`).
- Relatório de grupo (`relatorio/Relatorio_Final_Grupo20.docx`) com lacunas de resultados reais a preencher.
- Inquérito de contribuição individual (modelo do professor; não inventar o trabalho dos colegas).
- URL da instância ESTG **após** publicar e testar todos os componentes.
