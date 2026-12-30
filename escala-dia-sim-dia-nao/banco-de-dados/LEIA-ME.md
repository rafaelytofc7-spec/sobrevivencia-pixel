# DiaSim — banco de dados

Nome escolhido pelo usuário: **DiaSim** (alternativas eram FolgaCerta e EscalaViva). Nome de exibição; o pacote Android continua `br.com.hortifruti.escala` para atualizar por cima sem perder dados.

Banco SQLite offline, no aparelho. Arquivos:
- `diasim.sql` — esquema completo (CREATE TABLE e índices)
- `diasim-exemplo.db` — banco de exemplo criado e testado com consultas

## Tabelas
```
configuracao (1 linha)
  id, nome_app, data_referencia, referencia_eh_trabalho,
  hora_entrada, hora_saida, notificar, minutos_antes_notificacao,
  pin_hash, pin_sal, usar_digital, atualizado_em

marcacao_dia
  id, data (única), tipo [troca|extra|falta|acordo], observacao,
  criado_em, atualizado_em

acordo
  id, data, tipo [troca|banco_horas|folga|outro], pessoa,
  detalhes, cumprido, criado_em

registro_ponto
  id, data, tipo [entrada|saida], horario,
  metodo [digital|pin|sem_confirmacao], observacao, criado_em

feriado_personalizado
  id, data (única), nome, criado_em
```

Relações: as tabelas se ligam pela `data` (AAAA-MM-DD). Trabalho/folga do dia é calculado da `configuracao` (referência + paridade), invertido se houver marcação `troca` naquele dia. Feriados nacionais são calculados no aplicativo; só os personalizados ficam no banco. PIN nunca em texto puro: só `pin_hash` + `pin_sal`.

Consultas testadas no banco de exemplo: hoje é trabalho/folga, próxima folga, resumo de marcações do mês, histórico de ponto e acordos pendentes.
