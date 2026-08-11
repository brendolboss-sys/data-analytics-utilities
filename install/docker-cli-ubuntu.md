# Docker CLI (Docker Engine) no Ubuntu

Instalação do **Docker Engine** e da CLI direto no Ubuntu, pelo repositório oficial da Docker. Serve tanto para um Ubuntu nativo quanto para uma distro dentro do [WSL2](wsl2-windows.md).

Diferente do [Docker Desktop](docker-desktop-windows.md), aqui não há interface gráfica nem restrição de licença comercial (Apache 2.0).

## Requisitos

- Ubuntu 22.04 LTS, 24.04 LTS ou superior (64 bits).
- Acesso `sudo`.
- Se estiver no WSL2: **não** tenha a integração do Docker Desktop ligada para essa distro (os dois competem pelo mesmo socket).

## 1. Remova pacotes conflitantes

As distros trazem versões antigas e não oficiais que atrapalham:

```bash
$ for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    sudo apt-get remove -y $pkg
  done
```

É normal o `apt` dizer que alguns pacotes não estão instalados.

## 2. Adicione o repositório oficial da Docker

```bash
$ sudo apt-get update
$ sudo apt-get install -y ca-certificates curl

$ sudo install -m 0755 -d /etc/apt/keyrings
$ sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
$ sudo chmod a+r /etc/apt/keyrings/docker.asc

$ echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

$ sudo apt-get update
```

> Se você usa uma distro derivada do Ubuntu (Linux Mint, Pop!_OS, elementary), o `VERSION_CODENAME` pode não corresponder a um release do Ubuntu. Nesse caso, substitua o `$(. /etc/os-release ...)` pelo codename do Ubuntu base — ex.: `noble` para Mint 22.

## 3. Instale os pacotes

```bash
$ sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

O que é cada um:

| Pacote | Função |
|---|---|
| `docker-ce` | O daemon (Docker Engine) |
| `docker-ce-cli` | O comando `docker` |
| `containerd.io` | Runtime de containers usado pela engine |
| `docker-buildx-plugin` | `docker buildx` — builds avançados/multi-plataforma |
| `docker-compose-plugin` | `docker compose` (a v2, como subcomando) |

## 4. Rode o Docker sem `sudo`

Por padrão, o socket do Docker pertence ao grupo `docker`. Adicione seu usuário a ele:

```bash
$ sudo groupadd docker          # normalmente já existe; ignore o erro se existir
$ sudo usermod -aG docker $USER
```

Para o grupo passar a valer, **saia e entre de novo na sessão**:

- Ubuntu nativo: faça logout/login (ou reinicie).
- WSL2: no PowerShell, `wsl --shutdown` e reabra o Ubuntu.
- Atalho para a sessão atual: `newgrp docker`.

> **Nota de segurança:** pertencer ao grupo `docker` equivale a ter root na máquina — quem pode subir container pode montar `/` do host. Não adicione usuários que não deveriam ter privilégio administrativo.

## 5. Garanta que a engine sobe automaticamente

### Ubuntu nativo (systemd)

```bash
$ sudo systemctl enable --now docker.service containerd.service
$ systemctl is-enabled docker
```

### WSL2

Habilite o systemd na distro criando/editando `/etc/wsl.conf`:

```bash
$ sudo tee /etc/wsl.conf > /dev/null <<'EOF'
[boot]
systemd=true
EOF
```

Depois, no PowerShell: `wsl --shutdown`, reabra o Ubuntu e habilite o serviço:

```bash
$ sudo systemctl enable --now docker.service
```

Se o seu WSL for antigo e não suportar systemd, inicie manualmente quando precisar:

```bash
$ sudo service docker start
```

Para não precisar digitar a senha nesse caso, adicione ao final do `~/.bashrc`:

```bash
# inicia o daemon do Docker se ainda não estiver rodando
if ! service docker status > /dev/null 2>&1; then
    sudo service docker start > /dev/null 2>&1
fi
```

E libere só esse comando sem senha com `sudo visudo -f /etc/sudoers.d/docker`:

```
seunome ALL=(ALL) NOPASSWD: /usr/sbin/service docker *
```

## Verificação

```bash
$ docker --version
$ docker compose version
$ docker info | head -20
$ docker run --rm hello-world
```

Note que **não** deve haver `sudo` nos comandos acima. Se `docker run` só funciona com `sudo`, o passo 4 não foi concluído (falta o logout).

Teste com um Postgres, para usar com o [pgAdmin](pgadmin.md):

```bash
$ docker run --name pg-teste -e POSTGRES_PASSWORD=senha123 -p 5432:5432 -d postgres:16
$ docker ps
$ docker exec -it pg-teste psql -U postgres -c "SELECT version();"
$ docker rm -f pg-teste
```

## Comandos do dia a dia

| Comando | O que faz |
|---|---|
| `docker ps` / `docker ps -a` | Containers rodando / todos |
| `docker images` | Imagens locais |
| `docker logs -f <nome>` | Segue os logs |
| `docker exec -it <nome> bash` | Shell dentro do container |
| `docker stop <nome>` / `docker start <nome>` | Para / inicia |
| `docker rm -f <nome>` | Remove |
| `docker compose up -d` | Sobe o `compose.yaml` em background |
| `docker compose logs -f <serviço>` | Logs de um serviço |
| `docker compose down` | Derruba os serviços |
| `docker compose down -v` | Derruba e **apaga os volumes** |
| `docker volume ls` | Lista volumes |
| `docker system df` | Espaço ocupado |
| `docker system prune -a` | Limpa o que não está em uso |

## Atualização

O Docker é atualizado junto com o sistema, já que veio do repositório apt:

```bash
$ sudo apt update && sudo apt upgrade -y
```

Para atualizar só o Docker:

```bash
$ sudo apt install --only-upgrade -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

## Problemas comuns

**`permission denied while trying to connect to the Docker daemon socket`**
Falta o logout depois do `usermod -aG docker`. Rode `newgrp docker` (temporário) ou reinicie a sessão / `wsl --shutdown`.

**`Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?`**
O daemon não está de pé:

```bash
$ sudo systemctl status docker      # com systemd
$ sudo systemctl start docker
# ou, sem systemd:
$ sudo service docker start
```

**`System has not been booted with systemd as init system`** (no WSL2)
O systemd não está habilitado. Configure o `/etc/wsl.conf` do passo 5 ou use `sudo service docker start`.

**`E: Unable to locate package docker-ce`**
O repositório não foi adicionado corretamente. Confira o arquivo:

```bash
$ cat /etc/apt/sources.list.d/docker.list
```

O codename precisa ser um release válido do Ubuntu (`jammy`, `noble`, ...). Corrija e rode `sudo apt update`.

**`iptables` / erros de rede no WSL2**
Kernels antigos do WSL precisam do backend legado:

```bash
$ sudo update-alternatives --set iptables /usr/sbin/iptables-legacy
$ sudo update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy
$ sudo service docker restart
```

**A porta publicada não responde do Windows** (WSL2)
Use `-p 5432:5432` (não `-p 127.0.0.1:5432:5432`) e acesse por `localhost` no Windows — o WSL2 encaminha `localhost` automaticamente. Se não funcionar, `wsl --shutdown` costuma restaurar o encaminhamento.

**`no space left on device`**

```bash
$ docker system df
$ docker system prune -a           # sem volumes
$ docker system prune -a --volumes # inclui volumes órfãos — apaga dados
```

## Alternativa

- [Docker Desktop no Windows](docker-desktop-windows.md) — se você prefere interface gráfica e a licença não é um problema.
