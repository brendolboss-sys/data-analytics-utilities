# GitHub Desktop

O **GitHub Desktop** é o cliente gráfico oficial do GitHub: clone, branch, commit, push, pull e resolução de conflitos sem linha de comando. Ele não substitui o Git — instala e usa o Git internamente.

## Requisitos

- Windows 10 64 bits (1809+) / Windows 11, ou Ubuntu 22.04+.
- Uma conta no GitHub.
- ~500 MB em disco.

---

## Instalação no Windows

### Opção A — winget

```powershell
PS> winget install -e --id GitHub.GitHubDesktop
```

### Opção B — instalador manual

1. Acesse <https://desktop.github.com/>.
2. Clique em **Download for Windows (64bit)**.
3. Execute o `GitHubDesktopSetup-x64.exe`.
4. O instalador não faz perguntas: instala em `%LOCALAPPDATA%\GitHubDesktop` e abre o app.

> Não exige administrador. Ele se atualiza sozinho em background.

---

## Instalação no Ubuntu

A GitHub **não** publica build oficial para Linux. O que existe é o [**GitHub Desktop for Linux**](https://github.com/shiftkey/desktop), um fork mantido pela comunidade que empacota o mesmo código-fonte. Funciona bem, mas saiba que não é canal oficial.

### Opção A — repositório apt (fork da comunidade)

```bash
$ sudo mkdir -p /etc/apt/keyrings
$ wget -qO - https://apt.packages.shiftkey.dev/gpg.key | \
    gpg --dearmor | sudo tee /etc/apt/keyrings/shiftkey-packages.gpg > /dev/null

$ sudo sh -c 'echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/shiftkey-packages.gpg] https://apt.packages.shiftkey.dev/ubuntu/ any main" > /etc/apt/sources.list.d/shiftkey-packages.list'

$ sudo apt update
$ sudo apt install -y github-desktop
```

### Opção B — .deb direto

Baixe o `.deb` mais recente em <https://github.com/shiftkey/desktop/releases> e instale:

```bash
$ sudo apt install -y ./GitHubDesktop-linux-amd64-*.deb
```

### Opção C — Flatpak

```bash
$ flatpak install flathub io.github.shiftey.Desktop
$ flatpak run io.github.shiftey.Desktop
```

> **No WSL2:** não instale o GitHub Desktop dentro da distro. Instale a versão Windows — só note que ela não enxerga bem repositórios que vivem no sistema de arquivos do Linux. Para repositórios dentro do WSL, use o `git` pela linha de comando ou o VS Code com a extensão WSL.

---

## Configuração inicial

### 1. Faça login

**File → Options → Accounts → Sign in** (GitHub.com ou GitHub Enterprise). O app abre o navegador para autorizar via OAuth — não é preciso criar token manualmente.

### 2. Confira nome e e-mail dos commits

**File → Options → Git**:

- **Name:** seu nome (aparece no histórico).
- **Email:** use o **mesmo e-mail cadastrado no GitHub**, senão os commits não são atribuídos à sua conta.

Se você quer manter o e-mail privado, ative **Keep my email addresses private** nas configurações do GitHub e use o endereço `ID+usuario@users.noreply.github.com` que ele fornece.

### 3. Escolha o editor e o shell

**File → Options → Integrations**: defina o **External editor** (VS Code, etc.) e o **Shell**. Isso habilita **Repository → Open in <editor>** e `Ctrl + Shift + A`.

---

## Uso básico

### Clonar um repositório

**File → Clone repository** (`Ctrl + Shift + O`) → aba **GitHub.com** para escolher da lista, ou **URL** para colar um endereço → defina o **Local path** → **Clone**.

### Fluxo de trabalho de uma alteração

1. **Current branch** (topo) → **New branch** → nomeie (ex.: `feature-nova-query`) → **Create branch**.
2. Edite os arquivos no seu editor. O GitHub Desktop detecta as mudanças automaticamente na aba **Changes**.
3. Revise o diff. Desmarque arquivos que não devem entrar neste commit.
4. Escreva o **Summary** (título do commit) e a **Description** (opcional) no canto inferior esquerdo.
5. **Commit to feature-nova-query**.
6. **Publish branch** (na primeira vez) ou **Push origin**.
7. **Create Pull Request** (`Ctrl + R`) — abre o navegador já na tela do PR.

### Trazer atualizações

Com a branch principal selecionada: **Fetch origin** e depois **Pull origin**. Para atualizar sua branch de trabalho com a principal: **Branch → Update from main**.

## Verificação

- **File → Options → Accounts** mostra seu usuário logado.
- Clone qualquer repositório seu, crie um arquivo, faça um commit e um push. Se o commit aparece no GitHub com seu avatar, nome e e-mail estão corretos.
- **About GitHub Desktop** mostra a versão.

## Atalhos úteis

| Atalho | Ação |
|---|---|
| `Ctrl + Shift + O` | Clonar repositório |
| `Ctrl + Shift + A` | Abrir no editor externo |
| `Ctrl + Shift + G` | Abrir o repositório no navegador |
| `Ctrl + Enter` | Fazer o commit |
| `Ctrl + P` | Push |
| `Ctrl + Shift + P` | Pull |
| `Ctrl + R` | Criar Pull Request |
| `Ctrl + 1` / `Ctrl + 2` | Alterna entre Changes e History |
| `Ctrl + \`` | Abrir o terminal na pasta do repositório |

## Problemas comuns

**Os commits aparecem sem meu avatar / não contam nas contribuições**
O e-mail do commit não corresponde a nenhum e-mail verificado na sua conta. Corrija em **Options → Git** e refaça os próximos commits. Commits antigos precisam de `git rebase` para serem corrigidos — geralmente não vale o esforço.

**`Authentication failed` no push**
Faça logout e login novamente em **Options → Accounts**. O token OAuth expira ou é revogado às vezes.

**O repositório está em `\\wsl$\Ubuntu\...` e o app não funciona bem**
Comportamento conhecido: o GitHub Desktop Windows não lida bem com o sistema de arquivos do WSL (permissões e watchers de arquivo). Use o `git` pela linha de comando dentro do WSL, ou mova o repositório para o disco do Windows.

**Conflito de merge que o app não resolve**
O GitHub Desktop marca os arquivos em conflito e oferece **Open in editor**. Resolva os marcadores `<<<<<<<` / `=======` / `>>>>>>>` no editor, salve, e o app libera o botão **Continue merge**. Para casos complicados, **Repository → Open in Command Prompt** e resolva pelo `git`.

**`fatal: detected dubious ownership in repository`**
O Git considera o repositório de outro usuário. Marque como seguro:

```bash
$ git config --global --add safe.directory /caminho/do/repo
```

**A versão Linux não abre depois de uma atualização do sistema**
Reinstale via `sudo apt install --reinstall github-desktop`. Se persistir, apague o estado local: `rm -rf ~/.config/GitHub\ Desktop`.

**Não encontro o repositório na lista de clone**
Você precisa ter acesso a ele com a conta logada. Se for repositório de organização, confirme que a organização autorizou o app GitHub Desktop. Alternativa: clone pela **URL**.

## Alternativas

- **Git CLI** — `sudo apt install git` no Ubuntu; `winget install -e --id Git.Git` no Windows.
- **VS Code** — controle de versão embutido, funciona bem dentro do WSL.
- **GitKraken / Sourcetree / Fork** — clientes gráficos com mais recursos de histórico e rebase interativo.

## Próximos passos

- [Obsidian](obsidian-windows.md) — versione seu cofre de notas com o GitHub Desktop.
