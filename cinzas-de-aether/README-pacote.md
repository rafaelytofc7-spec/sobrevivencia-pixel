# Cinzas de Aether — RPG mágico apocalíptico

O mundo acabou, mas a magia ficou. Explore um mundo **infinito** gerado por
chunks, com céu de cinzas, neblina roxa, ruínas, cavernas, cristais de
Aether, runas, cajados, classes mágicas e Espectros da Cinza caçando à noite.

## Como abrir (Windows)

1. Extraia o ZIP inteiro para uma pasta (não rode de dentro do ZIP).
2. Dê dois cliques em **`Jogar - Cinzas de Aether.bat`**.
3. No menu, o jogo **Cinzas de Aether** e o mundo já vêm selecionados:
   é só clicar em jogar/entrar no mundo.

Não precisa instalar nada nem usar terminal. O pacote é portátil: mundos e
configurações ficam dentro desta pasta. Para backup, copie a pasta
`worlds/Blocos Procedurais` (o nome interno foi mantido para preservar o
mundo e o progresso da versão anterior).

> Se o Windows SmartScreen avisar na primeira abertura, clique em
> "Mais informações" e depois "Executar assim mesmo". O executável é o
> Luanti oficial 5.18.1 (portátil, 64 bits), sem assinatura comercial.

## Primeiros passos

Ao entrar, escolha um caminho mágico:

- **Guardião das Cinzas** — mais vida, mana equilibrada e cura mais forte.
- **Oráculo do Vazio** — muita mana e magias mais baratas, corpo frágil.
- **Andarilho Arcano** — rápido, salta mais alto e regenera mana andando.

Você começa com kit de mapeamento, tochas, maçãs, **Cajado da Luz**,
3 fragmentos de cristal e 1 runa. Troque de caminho quando quiser com
`/classe`.

## Controles e comandos

- **WASD** anda, **mouse** olha, **Espaço** pula, **Shift** corre
- **Clique esquerdo** quebra/ataca, **clique direito** coloca bloco ou conjura
  com cajado na mão
- **E** ou **I** inventário e grade de criação
- **F9** minimapa
- **1–8** ou rodinha do mouse troca o item da mão
- **T** abre o chat: `/missoes`, `/classe` e `/magias`
- **Esc** pausa/menu

## Magias e cajados

A mana aparece na barra azul e no canto superior direito. Ela regenera com o
tempo; usar um **fragmento de cristal** restaura 35 de mana.

| Cajado | Magia | Custo base |
|---|---|---:|
| Cajado da Luz das Cinzas | Luz arcana por 90 segundos | 12 |
| Cajado da Chama Verde | Cura feridas | 25 |
| Cajado do Vento do Vazio | Impulso na direção da mira | 18 |
| Cajado do Meteoro | Explosão controlada a distância | 40 |

Receita geral dos cajados, em coluna na grade de criação:
fragmento de cristal + item do elemento + graveto.

- Luz: tocha
- Cura: maçã
- Vento: fragmento de cristal extra
- Meteoro: fragmento de obsidiana

Runas são feitas com pedra, fragmentos de cristal e fragmento de mese.
Com runas e cristais dá para criar **Pedra Rúnica** e **Bloco de Cristal**,
que iluminam refúgios e ruínas.

## Mundo apocalíptico

- Céu avermelhado/roxo, nuvens escuras, neblina e estrelas visíveis.
- Terra cinzenta, grama murcha, pedra rachada, madeira e troncos queimados.
- Ruínas geradas no mundo: torres quebradas, arcos rúnicos e círculos de
  troncos queimados com pedra rúnica ou cristal.
- Cristais de Aether e pedra rúnica aparecem como minérios nas cavernas e
  nas profundezas.
- À noite surgem **Espectros da Cinza**. Eles perseguem e drenam vida;
  ao derrotá-los, derrubam fragmentos de cristal e, às vezes, runas.
  De dia, os espectros da superfície se desfazem.
- 7 capítulos de missões, XP/níveis e fome continuam guiando a progressão.
  O capítulo final recompensa com o Cajado do Meteoro.

## Chunks: 2 dos lados e 4 na frente

O pedido era carregar 2 chunks dos lados e 4 na frente. O motor Luanti
carrega os mapblocks (chunks de 16×16×16) em **distância simétrica** ao
redor do jogador — não existe configuração assimétrica "só na frente" sem
alterar o código do motor. O ajuste em `minetest.conf` é o equilíbrio mais
próximo:

- `max_block_send_distance = 4` — carrega até 4 mapblocks ao redor;
- `block_send_optimize_distance = 2` — prioridade máxima nos 2 mais próximos;
- `max_block_generate_distance = 4` e `viewing_range = 80`.

Se ficar lento, diminua esses valores e desligue bloom/luz volumétrica no
`minetest.conf`. Se o PC for forte, aumente a distância de visão.

## Base aberta e licenças

- **Motor:** Luanti 5.18.1 oficial, licença LGPL-2.1+.
  Site: https://www.luanti.org — código: https://github.com/luanti-org/luanti
- **Jogo base:** Minetest Game (commit
  `9e895af6e9feb98332fa1a778001442f5669bc20`), licenças LGPL/CC dos
  respectivos autores, preservadas em `games/blocos_procedurais/LICENSE.txt`
  e nos arquivos de cada mod.
- **Camada própria:** mods `indie_core` e `apocalipse_magico`, código,
  texturas, ícones, arte de menu e sons gerados para este pacote, licença MIT.
- Nenhum asset, nome ou código do Minecraft foi usado. Jogo genérico,
  sem informações pessoais.

## Limitações honestas

- Pacote montado e validado fora do Windows (estrutura, sintaxe Lua,
  executável PE 64 bits e testes funcionais com API simulada). Ainda não foi
  testado no seu PC: se der erro, mande foto da tela.
- Os espectros são inimigos simples próprios; ainda não há NPCs, chefões ou
  animais novos.
- Multiplayer existe no motor, mas este pacote vem pronto para um jogador.


## Tela inicial simples (1.1)

Pelo `Cinzas-de-Aether.exe`: **Jogar / Continuar** entra direto no mundo
salvo, **Novo mundo** cria um mundo novo sem formulário técnico e
**Como jogar** mostra os comandos. O `.bat` desta pasta também abre direto
no mundo padrão. Configuração leve em português, mundo infinito com
cavernas, survival com dano, missões/classes/mana ativos.
