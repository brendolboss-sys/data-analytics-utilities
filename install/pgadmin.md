# pgAdmin 4

O **pgAdmin 4** é o cliente gráfico oficial do PostgreSQL: navegação de schemas, editor de SQL, plano de execução visual, backup/restore e monitoramento de sessões.

Ele é uma aplicação web — mesmo a versão "desktop" abre um navegador embutido apontando para um servidor local.

## Requisitos

- Um PostgreSQL acessível (local, em container ou remoto).
- ~600 MB em disco.
- Windows 10/11, ou Ubuntu 22.04+ / Debian 12+.

---

## Instalação no Windows

### Opção A — winget

```powershell
PS> winget install -e --id PostgreSQL.pgAdmin
```

### Opção B — instalador manual

1. Acesse <https://www.pgadmin.org/download/pgadmin-4-windows/>.
2. Baixe o `.exe` da versão mais recente (ex.: `pgadmin4-9.x-x64.exe`).
3. Execute o instalador → **Next** → aceite a licença.
4. Em **Select Components**, mantenha **pgAdmin 4** marcado.
5. Instale (pede elevação de administrador) e finalize.

> Se você instalou o PostgreSQL no Windows pelo instalador da EnterpriseDB, o pgAdmin provavelmente já veio junto. Confira o Menu Iniciar antes de instalar de novo.

### Primeira abertura (Windows)

Na primeira execução, o pgAdmin pede para definir uma **senha mestra** (*master password*). Ela não é a senha do banco — serve para criptografar as senhas de conexão salvas localmente. Você pode desativá-la depois em **File → Preferences → Master password**.

---

## Instalação no Ubuntu

### Opção A — repositório oficial (recomendada)

```bash
# chave do repositório
$ curl -fsS https://www.pgadmin.org/static/packages_pgadmin_org.pub | \
    sudo gpg --dearmor -o /usr/share/keyrings/packages-pgadmin-org.gpg

# repositório
$ sudo sh -c 'echo "deb [signed-by=/usr/share/keyrings/packages-pgadmin-org.gpg] https://ftp.postgresql.org/pub/pgadmin/pgadmin4/apt/$(lsb_release -cs) pgadmin4 main" > /etc/apt/sources.list.d/pgadmin4.list'

$ sudo apt update
```

Escolha **um** dos modos:

```bash
# modo desktop (janela própria)
$ sudo apt install -y pgadmin4-desktop

# modo web (acessa pelo navegador em http://localhost/pgadmin4)
$ sudo apt install -y pgadmin4-web
$ sudo /usr/pgadmin4/bin/setup-web.sh     # pede e-mail e senha de login

# os dois
$ sudo apt install -y pgadmin4
```

> **Se o `apt update` falhar com 404:** o repositório pode ainda não ter pacotes para o codename da sua distro (acontece nos primeiros meses de um release novo). Nesse caso, aponte para o codename LTS anterior — troque `$(lsb_release -cs)` por `noble` (24.04) ou `jammy` (22.04) no comando do repositório. Ou use a Opção B.

### Opção B — pip (modo web, sem repositório)

Funciona em qualquer distro, inclusive dentro do [WSL2](wsl2-windows.md) sem interface gráfica:

```bash
$ sudo apt install -y python3-venv
$ python3 -m venv ~/.venvs/pgadmin
$ ~/.venvs/pgadmin/bin/pip install pgadmin4
$ ~/.venvs/pgadmin/bin/pgadmin4
```

Depois abra <http://127.0.0.1:5050> no navegador. No WSL2, esse endereço funciona direto no navegador do Windows.

### Opção C — container Docker

Útil se você já usa [Docker](docker-cli-ubuntu.md) e não quer instalar nada no sistema:

```bash
$ docker run --name pgadmin -d \
    -p 5050:80 \
    -e PGADMIN_DEFAULT_EMAIL=voce@exemplo.com \
    -e PGADMIN_DEFAULT_PASSWORD=senha123 \
    dpage/pgadmin4
```

Acesse <http://localhost:5050>.

> Dentro de um container, `localhost` é o próprio container — não o host. Para conectar a um Postgres que roda na sua máquina, use `host.docker.internal` como host (Docker Desktop) ou coloque os dois containers na mesma rede Docker e use o nome do serviço como host.

---

## Conectando a um servidor

1. No painel esquerdo (**Object Explorer**), clique com o botão direito em **Servers** → **Register** → **Server...**.
2. Aba **General** → **Name:** um rótulo qualquer (ex.: `Postgres local`).
3. Aba **Connection**:

| Campo | Valor típico |
|---|---|
| Host name/address | `localhost` (ou o host do container/servidor) |
| Port | `5432` |
| Maintenance database | `postgres` |
| Username | `postgres` |
| Password | a senha do banco |
| Save password | marque para não digitar sempre |

4. Se o servidor exigir TLS, vá em **Parameters** → **SSL mode** → `require`.
5. **Save**.

### Exemplo completo com Docker

```bash
$ docker run --name pg-dev -e POSTGRES_PASSWORD=senha123 -p 5432:5432 -d postgres:16
```

Conecte com host `localhost`, porta `5432`, usuário `postgres`, senha `senha123`.

## Verificação

Depois de conectar, expanda **Servers → Postgres local → Databases → postgres** e abra o **Query Tool** (ícone de raio, ou `Alt + Shift + Q`):

```sql
SELECT version();
SELECT current_database(), current_user;
```

Execute com `F5`. Se as duas consultas retornarem resultados, está tudo certo.

## Atalhos úteis

| Atalho | Ação |
|---|---|
| `Alt + Shift + Q` | Abre o Query Tool |
| `F5` | Executa a query |
| `F7` | `EXPLAIN` |
| `Shift + F7` | `EXPLAIN ANALYZE` |
| `Ctrl + Shift + K` | Comenta/descomenta as linhas selecionadas |
| `F8` | Executa e baixa o resultado como CSV |

## Problemas comuns

**`could not connect to server: Connection refused`**
O Postgres não está escutando naquele endereço/porta. Verifique:

```bash
$ docker ps                    # o container está de pé?
$ ss -tlnp | grep 5432         # alguém escuta na 5432?
```

Se o Postgres é nativo, confirme `listen_addresses = '*'` no `postgresql.conf` e reinicie o serviço.

**`FATAL: no pg_hba.conf entry for host "..."`**
O servidor recusa conexões daquele IP. Adicione uma linha ao `pg_hba.conf` do servidor e recarregue a configuração (`SELECT pg_reload_conf();`).

**`FATAL: password authentication failed for user "postgres"`**
Senha errada, ou o método de autenticação é `scram-sha-256` com uma senha gravada em `md5` (comum após upgrades). Redefina: `ALTER USER postgres PASSWORD 'novasenha';`.

**Esqueci a senha mestra do pgAdmin**
Não há recuperação. Apague o arquivo de configuração e reconfigure as conexões:

- Windows: `%APPDATA%\pgAdmin\pgadmin4.db`
- Linux: `~/.pgadmin/pgadmin4.db`

**A janela do pgAdmin desktop abre em branco (Ubuntu)**
Costuma ser o backend que não subiu. Rode pelo terminal para ver o erro: `/usr/pgadmin4/bin/pgadmin4`. Em ambientes com Wayland problemático, tente `GDK_BACKEND=x11 pgadmin4`.

**`setup-web.sh` falha com erro de Apache**
Habilite os módulos e reinicie:

```bash
$ sudo a2enmod wsgi
$ sudo systemctl restart apache2
```

**Não abre no WSL2 (modo desktop)**
O modo desktop precisa de servidor gráfico. Use `pgadmin4-web` ou a Opção B (pip) e acesse pelo navegador do Windows — é mais simples que configurar o WSLg.

## Alternativas

- **DBeaver** — cliente universal (Postgres, MySQL, BigQuery, etc.), útil se você trabalha com vários bancos.
- **psql** — CLI oficial: `sudo apt install postgresql-client`.
- [MySQL Workbench](mysql-workbench.md) — o equivalente para MySQL.
