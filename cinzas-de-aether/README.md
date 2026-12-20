# Cinzas de Aether

Versão atual: **1.1.1** — corrige a dependência circular entre os mods próprios (`apocalipse_magico` × `indie_core`) que fazia o jogo entrar e sair ao iniciar.

RPG mágico apocalíptico de blocos para PC (Windows), feito sobre o motor aberto Luanti.
Mundo infinito procedural com cavernas, mana, 3 classes (Guardião das Cinzas, Oráculo do Vazio e Andarilho Arcano), cajados, cristais/runas, Espectro da Cinza e missões.

## Como jogar
Baixe o `Cinzas-de-Aether.zip` na [Release mais recente](https://github.com/rafaelytofc7-spec/sobrevivencia-pixel/releases?q=cinzas), extraia e dê dois cliques em `Cinzas-de-Aether.exe`.
Abre uma tela simples: **Jogar / Continuar** entra direto no seu mundo, **Novo mundo** cria outro sem apagar o antigo e **Como jogar** mostra os comandos.
Se o Windows avisar (executável sem assinatura comercial): **Mais informações → Executar assim mesmo**.

## Como atualizar
Baixe o ZIP da versão nova na Release e abra o `.exe`: ele atualiza preservando seus mundos e progresso — não precisa reinstalar do zero.
O executável é gerado automaticamente pelo GitHub Actions (workflow `cinzas-de-aether.yml`) a cada mudança nesta pasta: ele baixa o Luanti oficial, monta o pacote com os mods próprios e publica o `.exe` + ZIP na Release `cinzas-v<versão>`.

## O que tem neste repositório
- `launcher/` — código-fonte do lançador (tela inicial amigável) e script de build.
- `tools/` — montagem do pacote e geração procedural das texturas/sons dos mods (os binários não ficam no repositório; são recriados no build).
- `VERSION.txt` — versão atual; é ela que nomeia a Release gerada.
- `game/mods/` — mods próprios do jogo (`apocalipse_magico` e `indie_core`), código Lua.
- `minetest.conf` — configuração amigável (pt_BR, gráficos leves, chunks raio 4).
- `LICENCAS.md` — créditos e licenças.

Fora do repositório: binários do motor Luanti (baixados no build), texturas/sons binários dos mods (gerados no build), o `.exe` pronto (publicado na Release) e mundos salvos.

## Créditos e licenças
Motor: Luanti (LGPL-2.1+). Jogo base: Minetest Game (licenças próprias, ver `LICENCAS.md`).
Mods próprios e lançador: código original deste projeto. Sem assets do Minecraft.
