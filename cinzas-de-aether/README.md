# Cinzas de Aether

Versão atual: **1.1.1** — corrige a dependência circular entre os mods próprios (`apocalipse_magico` × `indie_core`) que fazia o jogo entrar e sair ao iniciar.

RPG mágico apocalíptico de blocos para PC (Windows), feito sobre o motor aberto Luanti.
Mundo infinito procedural com cavernas, mana, 3 classes (Guardião das Cinzas, Oráculo do Vazio e Andarilho Arcano), cajados, cristais/runas, Espectro da Cinza e missões.

## Como jogar
Baixe o `Cinzas-de-Aether.zip` da versão mais recente, extraia e dê dois cliques em `Cinzas-de-Aether.exe`.
Abre uma tela simples: **Jogar / Continuar** entra direto no seu mundo, **Novo mundo** cria outro sem apagar o antigo e **Como jogar** mostra os comandos.
Se o Windows avisar (executável sem assinatura comercial): **Mais informações → Executar assim mesmo**.

## Como atualizar
Baixe o ZIP da versão nova e abra o `.exe`: ele atualiza sozinho preservando seus mundos e progresso.
O código-fonte fica nesta pasta `cinzas-de-aether/` do repositório público de jogos. O ZIP jogável (com o `.exe`) ainda não é publicado como Release aqui; quando sair versão nova, baixe o ZIP uma vez e pronto — não precisa reinstalar do zero, o progresso é preservado.

## O que tem neste repositório
- `launcher/` — código-fonte do lançador (tela inicial amigável) e script de build.
- `game/mods/` — mods próprios do jogo (`apocalipse_magico` e `indie_core`), código Lua.
- `minetest.conf` — configuração amigável (pt_BR, gráficos leves, chunks raio 4).
- `LICENCAS.md` — créditos e licenças.

Fora do repositório (ficam no pacote jogável): binários do motor Luanti, texturas/sons binários dos mods, o `.exe` pronto e mundos salvos. Veja `ASSETS-BINARIOS-FORA-DO-SNAPSHOT.txt`.

## Créditos e licenças
Motor: Luanti (LGPL-2.1+). Jogo base: Minetest Game (licenças próprias, ver `LICENCAS.md`).
Mods próprios e lançador: código original deste projeto. Sem assets do Minecraft.
