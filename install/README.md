# Guias de Instalação

Tutoriais passo a passo para montar o ambiente de trabalho de análise de dados.

## Índice

| Guia | Plataforma | Descrição |
|------|-----------|-----------|
| [Obsidian](obsidian-windows.md) | Windows | Base de conhecimento / documentação em Markdown |
| [WSL2](wsl2-windows.md) | Windows | Subsistema Linux dentro do Windows |
| [Docker Desktop](docker-desktop-windows.md) | Windows | Containers com interface gráfica (usa WSL2) |
| [Docker CLI](docker-cli-ubuntu.md) | Ubuntu / WSL2 | Docker Engine puro via linha de comando |
| [pgAdmin](pgadmin.md) | Windows / Ubuntu | Cliente gráfico para PostgreSQL |
| [MySQL Workbench](mysql-workbench.md) | Windows / Ubuntu | Cliente gráfico para MySQL |
| [GitHub Desktop](github-desktop.md) | Windows / Ubuntu | Cliente gráfico para Git/GitHub |

## Ordem recomendada de instalação

Se você está começando de uma máquina Windows limpa, siga nesta ordem:

1. **[WSL2](wsl2-windows.md)** — é pré-requisito do Docker Desktop e a base para rodar ferramentas Linux.
2. **[Docker Desktop](docker-desktop-windows.md)** *ou* **[Docker CLI no Ubuntu](docker-cli-ubuntu.md)** — escolha **um** dos dois (veja a comparação abaixo).
3. **[GitHub Desktop](github-desktop.md)** — para clonar e versionar os repositórios.
4. **[pgAdmin](pgadmin.md)** / **[MySQL Workbench](mysql-workbench.md)** — clientes de banco, conforme o que você usa.
5. **[Obsidian](obsidian-windows.md)** — documentação e anotações.

## Docker Desktop ou Docker CLI?

| | Docker Desktop (Windows) | Docker CLI (Ubuntu/WSL2) |
|---|---|---|
| Interface gráfica | Sim | Não (só terminal) |
| Consumo de recursos | Maior | Menor |
| Licença | Gratuita para uso pessoal e empresas pequenas; **paga** para empresas grandes | Apache 2.0, sempre gratuita |
| Integração com Windows | Nativa (`docker` funciona no PowerShell) | Só dentro do WSL/Linux |

**Recomendação:** se a licença comercial for um problema na sua empresa, use o [Docker CLI dentro do WSL2](docker-cli-ubuntu.md).

> **Atenção:** não instale os dois ao mesmo tempo na mesma distro WSL — os dois disputam o socket `/var/run/docker.sock` e o resultado é confuso de depurar.

## Convenções usadas nos guias

- Comandos com `PS>` rodam no **PowerShell do Windows**.
- Comandos com `$` rodam no **terminal Linux** (Ubuntu ou WSL2).
- Blocos marcados como `# Administrador` exigem terminal elevado (Windows) ou `sudo` (Linux).
