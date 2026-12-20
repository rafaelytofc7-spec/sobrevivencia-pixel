# Cinzas de Aether — executável único (.exe) v1.1

`Cinzas-de-Aether.exe` é um lançador Windows x86_64 com o jogo inteiro
embutido (Luanti + Cinzas de Aether) e uma **tela inicial simples em
português**: botões grandes **Jogar / Continuar** (entra direto no mundo
salvo via `luanti.exe --world <pasta> --go`, sem as telas técnicas de
criação de mundo), **Novo mundo** (cria `Mundo de Cinzas N` com semente
aleatória, sem apagar o antigo) e **Como jogar** (comandos básicos).

- Na primeira abertura/atualização, extrai para
  `%LOCALAPPDATA%\CinzasDeAether` preservando `worlds/` (progresso).
- A reconfiguração amigável (pt_BR, gráficos leves, som 0.7, chunks
  raio 4/prioridade 2, cavernas, survival com dano) é aplicada também ao
  `minetest.conf` de quem já tinha o jogo, preservando as demais linhas.
- `world.mt` é reparado se faltar ou estiver com gameid/mods errados,
  sem tocar nos dados do mundo.
- Requer Windows 10/11 64 bits (usa `tar.exe`, com PowerShell de reserva).
- Sem assinatura digital: SmartScreen pode avisar na primeira abertura.
- Licenças/créditos do Luanti e do Minetest Game vão dentro do pacote
  (`LICENCAS.md`, `LICENSE.txt`).

## Reconstruir

Pré-requisitos: Python 3 com Pillow, LLVM-MinGW em
`~/workspace/tools/llvm-mingw-20261020-ucrt-ubuntu-22.04-x86_64` e a pasta
do jogo em `~/workspace/your_files/blocos-procedurais-luanti`.

```bash
python3 build_exe.py
```
