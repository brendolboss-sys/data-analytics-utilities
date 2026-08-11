# Obsidian no Windows

O **Obsidian** é um editor de notas em Markdown que trabalha sobre uma pasta local de arquivos `.md`. Como os arquivos são texto puro, um cofre (*vault*) pode viver dentro de um repositório Git — o que o torna útil para documentar pipelines, dicionários de dados e decisões de arquitetura junto do código.

## Requisitos

- Windows 10 ou 11 (64 bits).
- ~500 MB livres em disco.
- Não precisa de conta: o Obsidian funciona 100% offline. Conta só é necessária para os serviços pagos (Sync e Publish).

## Instalação

### Opção A — winget (recomendada)

Abra o PowerShell (não precisa ser administrador):

```powershell
PS> winget install -e --id Obsidian.Obsidian
```

Se o comando `winget` não existir, instale o **Instalador de Aplicativo** pela Microsoft Store ou use a Opção B.

### Opção B — instalador manual

1. Acesse <https://obsidian.md/download>.
2. Baixe o instalador para Windows (`Obsidian-x.y.z.exe`).
3. Execute o arquivo baixado.
4. O instalador não faz perguntas — ele instala em `%LOCALAPPDATA%\Programs\obsidian` e abre o app ao terminar.

> O instalador padrão é por usuário e **não pede privilégios de administrador**. Se você precisa instalar para todos os usuários da máquina, use `winget install -e --id Obsidian.Obsidian --scope machine`.

## Primeiro uso: criando um cofre

Na tela inicial você tem três opções. Para documentação de projeto, prefira **Open folder as vault** apontando para uma pasta do repositório — assim as notas são versionadas junto do código.

1. Clique em **Open folder as vault**.
2. Selecione (ou crie) a pasta, por exemplo `C:\Users\<seu-usuario>\MeusProjetos\data-analytics-utilities\docs`.
3. Confirme em **Trust author and enable plugins** se o cofre for seu.

O Obsidian cria uma pasta oculta `.obsidian/` dentro do cofre com as configurações e plugins.

## Verificação

- O app abre e mostra o nome do cofre no canto inferior esquerdo.
- Crie uma nota com `Ctrl + N`, escreva algo e confira que o arquivo `.md` apareceu na pasta pelo Explorer.
- `Ctrl + ,` abre as configurações → **About** mostra a versão instalada.

## Atalhos essenciais

| Atalho | Ação |
|---|---|
| `Ctrl + N` | Nova nota |
| `Ctrl + O` | Busca rápida por nota |
| `Ctrl + Shift + F` | Busca no conteúdo de todas as notas |
| `Ctrl + P` | Paleta de comandos |
| `Ctrl + E` | Alterna entre edição e leitura |
| `Ctrl + K` | Insere link |
| `[[` | Link para outra nota (autocompleta) |
| `Ctrl + ,` | Configurações |

## Configuração recomendada para uso com Git

Em **Settings → Files and links**:

- **Default location for new attachments:** `In subfolder under current folder` com o nome `attachments` — evita que imagens colem na raiz do repositório.
- **Use [[Wikilinks]]:** desligue se você quiser que os links funcionem também no GitHub (que renderiza `[texto](arquivo.md)`, mas não `[[arquivo]]`).

No `.gitignore` do repositório, adicione:

```gitignore
# Obsidian — estado local da interface, não versionar
.obsidian/workspace.json
.obsidian/workspace-mobile.json
.obsidian/cache
.trash/
```

Mantenha o resto de `.obsidian/` versionado se você quiser compartilhar plugins e temas com o time.

## Plugins úteis (opcional)

Instale em **Settings → Community plugins → Browse** (é preciso desligar o *Restricted mode* antes).

| Plugin | Para que serve |
|---|---|
| **Git** | Commit/push do cofre pelo próprio Obsidian |
| **Dataview** | Consultas tipo SQL sobre as notas e seus metadados |
| **Excalidraw** | Diagramas desenhados à mão dentro das notas |
| **Templater** | Templates com variáveis (data, título, etc.) |
| **Advanced Tables** | Edição decente de tabelas Markdown |

## Problemas comuns

**`winget` não é reconhecido**
O App Installer da Microsoft não está presente. Instale-o pela Microsoft Store ou use a Opção B.

**O Obsidian não abre / tela branca**
Renomeie a pasta `%APPDATA%\obsidian` para `obsidian.bak` e abra o app novamente — isso reseta o estado global sem apagar suas notas (que ficam no cofre, não ali).

**O cofre está em `/mnt/c` ou dentro do WSL e está lento**
Aponte o cofre para uma pasta nativa do Windows. O Obsidian é um app Windows e sofre com a latência do sistema de arquivos do WSL.

**Sincronização entre máquinas**
Três caminhos: Obsidian Sync (pago, criptografado ponta a ponta), Git (gratuito, ótimo para texto, ruim para resolver conflitos de anexos binários) ou OneDrive/Drive (simples, mas gera conflito se o app ficar aberto nas duas máquinas ao mesmo tempo).

## Próximos passos

- [GitHub Desktop](github-desktop.md) — para versionar o cofre sem usar a linha de comando.
