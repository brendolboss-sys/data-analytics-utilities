# Docker Desktop no Windows

O **Docker Desktop** empacota o Docker Engine, a CLI, o Docker Compose, o Kubernetes e uma interface gráfica em um único instalador. No Windows ele roda os containers dentro do WSL2.

## Requisitos

- **[WSL2 instalado e funcionando](wsl2-windows.md)** — faça isso primeiro.
- Windows 11 (64 bits) ou Windows 10 versão 22H2 ou superior, build 19045+.
- 4 GB de RAM no mínimo (8 GB+ na prática).
- Virtualização habilitada na BIOS/UEFI.
- ~4 GB livres em disco para a instalação, mais espaço para as imagens.

### Licenciamento — leia antes de instalar

O Docker Desktop é gratuito para uso pessoal, educação, projetos open source e empresas com **até 250 funcionários e menos de US$ 10 milhões** de receita anual. Acima disso, exige assinatura paga por usuário.

Se sua empresa está acima desse limite e não tem licença, use o [Docker CLI dentro do WSL2](docker-cli-ubuntu.md) — mesma engine, sem interface gráfica, sob licença Apache 2.0.

## Instalação

### Opção A — winget

```powershell
PS> winget install -e --id Docker.DockerDesktop
```

### Opção B — instalador manual

1. Acesse <https://www.docker.com/products/docker-desktop/> e baixe **Docker Desktop for Windows** (`Docker Desktop Installer.exe`).
   - Verifique a arquitetura: há builds separadas para **x86_64** (Intel/AMD) e **ARM64** (Snapdragon X, etc.).
2. Execute o instalador.
3. Na tela de configuração, mantenha marcado:
   - ✅ **Use WSL 2 instead of Hyper-V (recommended)**
   - ✅ **Add shortcut to desktop**
4. Clique em **Ok** e aguarde (leva alguns minutos).
5. Clique em **Close and restart** — o reboot é necessário.

### Pós-instalação

1. Abra o **Docker Desktop** pelo Menu Iniciar.
2. Aceite o **Docker Subscription Service Agreement**.
3. Pode pular o login (**Continue without signing in**) — a conta só é necessária para Docker Hub privado e Scout.
4. Espere o ícone da baleia na bandeja do sistema ficar estável. Enquanto estiver animado, a engine ainda está subindo.

### Habilite a integração com o WSL

Essa etapa é o que faz o comando `docker` funcionar dentro do Ubuntu:

1. **Settings** (⚙️) → **Resources** → **WSL integration**.
2. Marque **Enable integration with my default WSL distro**.
3. Na lista abaixo, ligue o toggle da sua distro (ex.: `Ubuntu`).
4. **Apply & restart**.

## Verificação

No PowerShell **e** dentro do Ubuntu, os dois devem responder igual:

```powershell
PS> docker --version
PS> docker compose version
PS> docker run --rm hello-world
```

A saída de `hello-world` termina com:

```
Hello from Docker!
This message shows that your installation appears to be working correctly.
```

Teste também um container de banco, que é o uso mais comum aqui:

```powershell
PS> docker run --name pg-teste -e POSTGRES_PASSWORD=senha123 -p 5432:5432 -d postgres:16
PS> docker ps
```

Agora esse Postgres pode ser acessado pelo [pgAdmin](pgadmin.md) em `localhost:5432`, usuário `postgres`, senha `senha123`.

Para limpar o teste:

```powershell
PS> docker rm -f pg-teste
```

## Comandos do dia a dia

| Comando | O que faz |
|---|---|
| `docker ps` | Containers rodando |
| `docker ps -a` | Todos os containers, incluindo parados |
| `docker images` | Imagens baixadas |
| `docker logs -f <nome>` | Acompanha os logs de um container |
| `docker exec -it <nome> bash` | Abre um shell dentro do container |
| `docker stop <nome>` / `docker start <nome>` | Para / inicia |
| `docker rm -f <nome>` | Remove o container |
| `docker compose up -d` | Sobe os serviços do `compose.yaml` em background |
| `docker compose down` | Derruba os serviços |
| `docker compose down -v` | Derruba **e apaga os volumes** (perde os dados) |
| `docker system df` | Quanto espaço o Docker está usando |
| `docker system prune -a` | Remove imagens, containers e redes não usados |

## Configuração recomendada

**Limite os recursos** — o Docker Desktop no WSL2 herda o limite do `.wslconfig`. Crie ou edite `C:\Users\<SeuUsuario>\.wslconfig`:

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB
```

Depois: `wsl --shutdown` e reabra o Docker Desktop.

**Não inicie com o Windows** se você usa o Docker esporadicamente: **Settings → General** → desmarque **Start Docker Desktop when you sign in to your computer**. Ele consome RAM constante quando ativo.

## Problemas comuns

**`Docker Desktop - WSL update failed` ou `WSL 2 installation is incomplete`**

```powershell
PS> wsl --update
PS> wsl --shutdown
```

E reinicie o Docker Desktop.

**`docker: command not found` dentro do Ubuntu**
A integração com o WSL não está ligada. Volte em **Settings → Resources → WSL integration** e ative a distro. Depois, feche e reabra o terminal do Ubuntu (a variável `PATH` só é recarregada em uma nova sessão).

**`error during connect: ... The system cannot find the file specified` (ou `dockerDesktopLinuxEngine`)**
A engine não está rodando. Abra o Docker Desktop e espere a baleia parar de animar. Se ficar travado em `starting`, use **Troubleshoot** (🐞) → **Restart**.

**`Hardware assisted virtualization and data execution protection must be enabled in the BIOS`**
Habilite VT-x/AMD-V (SVM) na BIOS. Confirme também que o Hyper-V está ativo:

```powershell
# Administrador
PS> dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
```

**`ports are not available: bind: Only one usage of each socket address`**
Outro processo já usa a porta. Descubra qual:

```powershell
PS> netstat -ano | findstr :5432
PS> Get-Process -Id <PID>
```

Mate o processo ou mude a porta do host no `-p 5433:5432`.

**O disco está enchendo (`ext4.vhdx` gigante)**
O arquivo virtual do Docker não encolhe sozinho. Limpe e compacte:

```powershell
PS> docker system prune -a --volumes    # atenção: apaga volumes não usados
PS> wsl --shutdown
PS> Optimize-VHD -Path "$env:LOCALAPPDATA\Docker\wsl\disk\docker_data.vhdx" -Mode Full
```

`Optimize-VHD` exige o módulo Hyper-V. Sem ele, use `diskpart` com `compact vdisk`.

**Conflito com Docker CLI instalado no WSL**
Se você já instalou o `docker-ce` dentro do Ubuntu, remova-o antes de ligar a integração:

```bash
$ sudo apt remove -y docker-ce docker-ce-cli containerd.io
$ sudo systemctl disable --now docker.socket docker.service
```

## Alternativa

- [Docker CLI no Ubuntu / WSL2](docker-cli-ubuntu.md) — sem interface gráfica, sem restrição de licença, menor consumo.
