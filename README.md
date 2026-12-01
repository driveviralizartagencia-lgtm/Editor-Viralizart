# Editor de vídeo da agência (plugin do Claude Code)

Plugin `editor-video` com três comandos:

| Comando | O que faz |
|---|---|
| `/editor-video:configurar` | Prepara o computador: FFmpeg, whisper.cpp, modelo de transcrição e a pasta `meu-editor` |
| `/editor-video:editar <marca> <vídeo>` | Edita no padrão da agência: corte, cor, lettering e vinheta, com aprovação dos cortes e dos letterings |
| `/editor-video:nova-marca <nome>` | Cadastra um cliente novo (fontes, cores, logos, vinheta) |

Requisitos: Windows 10/11, Claude Code (app desktop ou terminal), plano Claude Pro ou superior, ~3 GB livres, acesso de leitura a este repositório.

## Instalar (cada editor, uma vez)

1. **Acesso ao repositório.** Peça para ser adicionado ao repositório privado no GitHub. O Claude Code usa o login do Git da máquina. O jeito mais simples é instalar o GitHub CLI e entrar:
   ```powershell
   winget install --id GitHub.cli -e
   gh auth login
   gh auth setup-git
   ```
2. **Adicionar o catálogo e instalar o plugin.** Numa conversa do Claude Code, digite:
   ```
   /plugin marketplace add <usuario-ou-org>/<repositorio>
   /plugin install editor-video@viralizart
   ```
   (No app desktop, depois de adicionar o catálogo uma vez, o plugin também aparece em **+ → Plugins → Browse plugins**.)
3. **Configurar a máquina.** Ainda no Claude: `/editor-video:configurar` e aprove a instalação.

## Usar

1. Coloque o vídeo bruto em `%USERPROFILE%\meu-editor\originais\`.
2. Abra o Claude Code na pasta `meu-editor` e digite, por exemplo:
   `/editor-video:editar HomeFit originais\C5142.MP4`
3. Aprove a lista de cortes e depois a tabela de letterings. O vídeo sai em `meu-editor\previas\`.

## Atualizações

Quem mantém o repositório sobe a versão em `plugins/editor-video/.claude-plugin/plugin.json` (`"version"`) a cada mudança e publica. Nos editores:
```
/plugin marketplace update viralizart
```
ou em `/plugin` → aba Installed → **Update now**. Também dá para ligar a atualização automática em `/plugin` → Marketplaces.

## Estrutura

```
.claude-plugin/marketplace.json        catálogo (nome: viralizart)
plugins/editor-video/
  .claude-plugin/plugin.json           nome e versão do plugin
  skills/editar|configurar|nova-marca  instruções de cada comando
  scripts/*.ps1                        analisar, cortar, letterings, finalizar, configurar
  estilo/guia.md                       guia de estilo aprovado (+ exemplos/ e cores/)
  marcas/<Marca>/                      marca.json, marca.md, fontes, logos, vinheta
```

## Adicionar uma marca para todos

Cadastre com `/editor-video:nova-marca`, teste, copie a pasta da marca para `plugins/editor-video/marcas/`, suba a versão no `plugin.json` e publique.

⚠️ **Fontes:** as fontes vão junto no repositório. Confirme que a licença de cada fonte permite uso pela equipe.
