# WSL2 no Windows

O **WSL2** (Windows Subsystem for Linux, versão 2) roda um kernel Linux real dentro do Windows, em uma máquina virtual leve. É pré-requisito do [Docker Desktop](docker-desktop-windows.md) e a forma mais prática de usar ferramentas de dados que só existem no Linux.

## Requisitos

- Windows 11, ou Windows 10 versão 2004 (build 19041) ou superior.
  Para conferir: `Win + R` → digite `winver` → Enter.
- Virtualização habilitada na BIOS/UEFI (na maioria dos PCs modernos já vem ligada).
  Para conferir: `Ctrl + Shift + Esc` → aba **Desempenho** → **CPU** → procure **Virtualização: Habilitada**.
- Cerca de 5 GB livres em disco para a distro + pacotes.

## Instalação

### 1. Abra o PowerShell como Administrador

Menu Iniciar → digite `PowerShell` → clique com o botão direito em **Windows PowerShell** → **Executar como administrador**.

### 2. Instale o WSL com a distro padrão (Ubuntu)

```powershell
# Administrador
PS> wsl --install
```

Esse único comando faz tudo: habilita os recursos `Virtual Machine Platform` e `Windows Subsystem for Linux`, baixa o kernel do WSL2, define o WSL2 como versão padrão e instala o Ubuntu.

### 3. Reinicie o computador

Obrigatório — os recursos de virtualização só são ativados após o reboot.

```powershell
PS> Restart-Computer
```

### 4. Configure o usuário Linux

Depois do reboot, o Ubuntu abre automaticamente (ou abra pelo Menu Iniciar → **Ubuntu**) e pede:

```
Enter new UNIX username: seunome
New password:
Retype new password:
```

Regras importantes:

- O usuário **não precisa** ser igual ao do Windows.
- A senha **não aparece na tela** enquanto você digita — isso é normal, continue digitando.
- Guarde essa senha: ela é usada em todo comando `sudo`.

### 5. Atualize os pacotes

```bash
$ sudo apt update && sudo apt upgrade -y
```

## Verificação

No PowerShell:

```powershell
PS> wsl --list --verbose
```

Saída esperada (o `*` marca a distro padrão, e a versão deve ser `2`):

```
  NAME      STATE           VERSION
* Ubuntu    Running         2
```

E dentro do Ubuntu:

```bash
$ uname -r          # deve mostrar algo como 5.15.x-microsoft-standard-WSL2
$ lsb_release -a    # confirma a versão do Ubuntu
```

## Comandos do dia a dia

| Comando (PowerShell) | O que faz |
|---|---|
| `wsl` | Entra na distro padrão |
| `wsl -d Ubuntu` | Entra em uma distro específica |
| `wsl --list --online` | Lista distros disponíveis para instalar |
| `wsl --install -d Debian` | Instala outra distro |
| `wsl --shutdown` | Desliga todas as distros (resolve 90% dos travamentos) |
| `wsl --terminate Ubuntu` | Desliga só uma distro |
| `wsl --update` | Atualiza o kernel do WSL |
| `wsl --set-default Ubuntu` | Define a distro padrão |
| `wsl --unregister Ubuntu` | **Apaga a distro e todos os dados dela** |
| `explorer.exe .` | Abre a pasta atual do Linux no Explorer do Windows |

## Acesso entre os dois sistemas

- **Windows → Linux:** no Explorer, digite `\\wsl$\Ubuntu\home\seunome` (ou use o atalho **Linux** na barra lateral).
- **Linux → Windows:** os discos ficam montados em `/mnt/c`, `/mnt/d`, etc.

> **Regra de desempenho:** mantenha os projetos **dentro** do sistema de arquivos Linux (`~/projetos`), não em `/mnt/c/...`. O acesso cruzado entre os sistemas de arquivos é dezenas de vezes mais lento — `git status` e `npm install` em `/mnt/c` chegam a levar minutos.

## Configuração recomendada (opcional)

Crie o arquivo `C:\Users\<SeuUsuario>\.wslconfig` para limitar recursos — sem isso o WSL2 pode consumir até 50%–80% da RAM da máquina:

```ini
[wsl2]
memory=8GB          # ajuste para ~50% da sua RAM total
processors=4        # número de núcleos
swap=2GB
localhostForwarding=true
```

Aplique com `wsl --shutdown` e abra o Ubuntu novamente.

## Problemas comuns

**`WslRegisterDistribution failed with error: 0x80370102`**
A virtualização está desabilitada. Entre na BIOS/UEFI e habilite **Intel VT-x** ou **AMD-V** / **SVM Mode**. Se você usa VirtualBox ou VMware antigos, eles podem estar segurando o Hyper-V — atualize-os.

**`O sistema não pode encontrar o caminho especificado` ao rodar `wsl --install`**
Sua build do Windows é antiga. Rode o Windows Update e tente de novo, ou habilite os recursos manualmente:

```powershell
# Administrador
PS> dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
PS> dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
PS> Restart-Computer
```

Depois do reboot, baixe e instale o [pacote de atualização do kernel WSL2](https://wslstorestorage.blob.core.windows.net/wslblob/wsl_update_x64.msi) e rode `wsl --set-default-version 2`.

**A distro está na versão 1 em vez de 2**

```powershell
PS> wsl --set-version Ubuntu 2
PS> wsl --set-default-version 2   # para as próximas instalações
```

**Sem acesso à internet dentro do WSL**
Normalmente é DNS. Primeiro tente `wsl --shutdown` e reabrir. Se persistir, force o DNS:

```bash
$ sudo rm /etc/resolv.conf
$ sudo bash -c 'echo "nameserver 8.8.8.8" > /etc/resolv.conf'
$ sudo bash -c 'echo "[network]" > /etc/wsl.conf'
$ sudo bash -c 'echo "generateResolvConf = false" >> /etc/wsl.conf'
```

**Esqueci a senha do usuário Linux**

```powershell
PS> wsl -u root
```

Dentro do root: `passwd seunome`.

**O `Vmmem` / `vmmemWSL` está consumindo toda a RAM**
Crie o `.wslconfig` descrito acima e rode `wsl --shutdown`.

## Próximos passos

- [Docker Desktop no Windows](docker-desktop-windows.md) — usa o WSL2 como backend.
- [Docker CLI no Ubuntu](docker-cli-ubuntu.md) — alternativa sem interface gráfica, direto na distro.
