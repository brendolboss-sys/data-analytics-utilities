# MySQL Workbench

O **MySQL Workbench** é o cliente gráfico oficial do MySQL: editor de SQL, modelagem ER, administração de usuários, import/export de dumps e monitoramento de performance.

## Requisitos

- Um MySQL (ou MariaDB) acessível — local, em container ou remoto.
- ~500 MB em disco.
- Windows 10/11 (64 bits) ou Ubuntu 22.04+.
- No Windows: **Visual C++ Redistributable 2019 ou superior** (o instalador avisa e oferece o download se estiver faltando).

> **Compatibilidade:** o Workbench funciona bem com MySQL 8.x. Com MariaDB ele conecta e executa queries, mas as telas de administração e alguns recursos de modelagem podem apresentar erros — o MariaDB não é oficialmente suportado.

---

## Instalação no Windows

### Opção A — winget

```powershell
PS> winget install -e --id Oracle.MySQLWorkbench
```

### Opção B — instalador manual

1. Acesse <https://dev.mysql.com/downloads/workbench/>.
2. Selecione **Microsoft Windows** e baixe o `.msi`.
3. Na tela de download, clique em **No thanks, just start my download** — não é preciso criar conta Oracle.
4. Execute o `.msi` → **Next** → escolha **Complete** → **Install**.
5. Se aparecer um aviso sobre o Visual C++ Redistributable, instale-o pelo link oferecido e rode o `.msi` novamente.

### Opção C — MySQL Installer (se você também quer o servidor)

Baixe o **MySQL Installer for Windows** em <https://dev.mysql.com/downloads/installer/>, escolha o setup type **Custom** e selecione:

- `MySQL Server` (o banco)
- `MySQL Workbench` (o cliente)
- `MySQL Shell` (CLI moderna)

Durante a configuração do servidor, na tela **Authentication Method**, prefira **Use Strong Password Encryption** e anote a senha do `root`.

---

## Instalação no Ubuntu

O Workbench **não** está nos repositórios padrão do Ubuntu em versões recentes. Há três caminhos.

### Opção A — Snap (mais simples)

```bash
$ sudo snap install mysql-workbench-community
```

Snaps rodam confinados. Se você precisa abrir/salvar arquivos fora da home (dumps, certificados), conecte a interface:

```bash
$ sudo snap connect mysql-workbench-community:ssh-keys
$ sudo snap connect mysql-workbench-community:removable-media
```

### Opção B — .deb oficial da Oracle

1. Acesse <https://dev.mysql.com/downloads/workbench/> e escolha **Ubuntu Linux** + a versão da sua distro.
2. Baixe o `.deb` e instale:

```bash
$ sudo apt install -y ./mysql-workbench-community_*.deb
```

O `apt install ./arquivo.deb` resolve as dependências automaticamente — não use `dpkg -i` direto.

> A Oracle publica `.deb` apenas para as versões LTS que estão no ciclo de suporte. Se não houver build para a sua distro, use a Opção A ou C.

### Opção C — repositório apt da Oracle

```bash
$ curl -LO https://dev.mysql.com/get/mysql-apt-config_0.8.33-1_all.deb
$ sudo apt install -y ./mysql-apt-config_0.8.33-1_all.deb
$ sudo apt update
$ sudo apt install -y mysql-workbench-community
```

Na tela de configuração do `mysql-apt-config`, confirme a versão do MySQL e selecione **Ok**. Confira o número da versão do pacote de config na página <https://dev.mysql.com/downloads/repo/apt/> — ela muda com o tempo.

---

## Conectando a um servidor

1. Na tela inicial, clique no **+** ao lado de **MySQL Connections**.
2. Preencha:

| Campo | Valor típico |
|---|---|
| Connection Name | `MySQL local` |
| Connection Method | `Standard (TCP/IP)` |
| Hostname | `127.0.0.1` |
| Port | `3306` |
| Username | `root` |
| Password | **Store in Vault...** → digite a senha |
| Default Schema | (opcional) |

3. Clique em **Test Connection** para validar antes de salvar.
4. **OK** e dê duplo clique na conexão criada.

> Prefira `127.0.0.1` a `localhost`: em algumas configurações, `localhost` faz o cliente tentar um socket Unix em vez de TCP, e a conexão falha mesmo com o servidor de pé.

### Conexão via túnel SSH

Para bancos que só aceitam conexão de dentro da rede:

- **Connection Method:** `Standard TCP/IP over SSH`
- **SSH Hostname:** `bastion.exemplo.com:22`
- **SSH Username / SSH Key File:** suas credenciais de acesso ao bastion
- **MySQL Hostname:** `127.0.0.1` (endereço do banco **visto pelo bastion**)
- **MySQL Server Port:** `3306`

### Exemplo completo com Docker

```bash
$ docker run --name mysql-dev \
    -e MYSQL_ROOT_PASSWORD=senha123 \
    -p 3306:3306 -d mysql:8
```

Conecte com host `127.0.0.1`, porta `3306`, usuário `root`, senha `senha123`.

## Verificação

Abra a conexão e rode no editor de SQL (`Ctrl + T` abre uma nova aba):

```sql
SELECT VERSION();
SHOW DATABASES;
SELECT CURRENT_USER();
```

Execute com `Ctrl + Enter` (só a instrução sob o cursor) ou `Ctrl + Shift + Enter` (todo o script).

## Atalhos úteis

| Atalho | Ação |
|---|---|
| `Ctrl + T` | Nova aba de query |
| `Ctrl + Enter` | Executa a instrução atual |
| `Ctrl + Shift + Enter` | Executa todo o script |
| `Ctrl + /` | Comenta/descomenta |
| `Ctrl + B` | Formata o SQL (*Beautify*) |
| `Ctrl + Space` | Autocomplete |
| `Ctrl + Alt + X` | `EXPLAIN` visual da query |

## Import e export de dumps

Pela interface: **Server → Data Export** / **Data Import**.

Pela linha de comando, que é mais rápido e confiável para bases grandes:

```bash
# export
$ mysqldump -h 127.0.0.1 -u root -p --single-transaction meu_banco > dump.sql

# import
$ mysql -h 127.0.0.1 -u root -p meu_banco < dump.sql
```

Instale só os clientes CLI com `sudo apt install -y mysql-client`.

## Problemas comuns

**`Can't connect to MySQL server on '127.0.0.1' (111)`**
Nada escutando na porta:

```bash
$ ss -tlnp | grep 3306
$ docker ps                       # se for container
$ sudo systemctl status mysql     # se for nativo
```

**`Access denied for user 'root'@'localhost'`**
Em instalações nativas recentes do Ubuntu, o `root` do MySQL usa o plugin `auth_socket` — ele só autentica via socket local como root do sistema, e não aceita senha. Entre com `sudo mysql` e crie um usuário próprio:

```sql
CREATE USER 'seunome'@'%' IDENTIFIED BY 'senhaforte';
GRANT ALL PRIVILEGES ON *.* TO 'seunome'@'%' WITH GRANT OPTION;
FLUSH PRIVILEGES;
```

**`Authentication plugin 'caching_sha2_password' cannot be loaded`**
Workbench antigo contra MySQL 8. Atualize o Workbench. Se não for possível, altere o usuário no servidor:

```sql
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'senha';
```

**O Workbench abre e fecha na hora, ou some após a splash screen (Ubuntu)**
Normalmente é problema de renderização. Rode pelo terminal para ver o erro real:

```bash
$ mysql-workbench
# em sessões Wayland:
$ GDK_BACKEND=x11 mysql-workbench
```

**`Error Code: 2013. Lost connection to MySQL server during query`**
Query longa estourando o timeout. Em **Edit → Preferences → SQL Editor**, aumente **DBMS connection read timeout** (padrão 600 s) e desmarque **Limit Rows** se estiver puxando muitos registros.

**`The MySQL server is running with the --secure-file-priv option`** ao usar `LOAD DATA`
Use `LOAD DATA LOCAL INFILE` e habilite o import local em **Advanced → Others** da conexão: `OPT_LOCAL_INFILE=1`.

**Não abre no WSL2**
O Workbench precisa de interface gráfica. Instale a versão Windows (ela conecta em bancos rodando no WSL sem problema, via `127.0.0.1`) em vez de tentar rodá-lo dentro da distro.

## Alternativas

- **DBeaver** — cliente universal, suporta MySQL e MariaDB igualmente bem.
- **mysql / mysqlsh** — CLIs oficiais.
- [pgAdmin](pgadmin.md) — o equivalente para PostgreSQL.
