-- FolgaCerta - banco de dados SQLite (offline, no aparelho)
-- Aplicativo de escala dia sim / dia nao. Pacote Android nao muda: br.com.hortifruti.escala
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA user_version = 1;

-- Configuracao unica da escala (uma linha, id = 1)
CREATE TABLE IF NOT EXISTS configuracao (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  nome_app TEXT NOT NULL DEFAULT 'FolgaCerta',
  data_referencia TEXT NOT NULL,              -- AAAA-MM-DD: um dia conhecido
  referencia_eh_trabalho INTEGER NOT NULL DEFAULT 1 CHECK (referencia_eh_trabalho IN (0,1)),
  hora_entrada TEXT NOT NULL DEFAULT '07:00', -- HH:MM
  hora_saida TEXT NOT NULL DEFAULT '19:00',
  notificar INTEGER NOT NULL DEFAULT 1 CHECK (notificar IN (0,1)),
  minutos_antes_notificacao INTEGER NOT NULL DEFAULT 15 CHECK (minutos_antes_notificacao >= 0),
  pin_hash TEXT,                              -- hash (ex. SHA-256 com sal), NUNCA o PIN em texto puro
  pin_sal TEXT,
  usar_digital INTEGER NOT NULL DEFAULT 1 CHECK (usar_digital IN (0,1)),
  atualizado_em TEXT NOT NULL DEFAULT (datetime('now','localtime'))
);

-- Marcacoes por dia: troca, extra, falta ou acordo
CREATE TABLE IF NOT EXISTS marcacao_dia (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data TEXT NOT NULL UNIQUE,                  -- AAAA-MM-DD
  tipo TEXT NOT NULL CHECK (tipo IN ('troca','extra','falta','acordo')),
  observacao TEXT,
  criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')),
  atualizado_em TEXT NOT NULL DEFAULT (datetime('now','localtime'))
);
CREATE INDEX IF NOT EXISTS idx_marcacao_data ON marcacao_dia(data);
CREATE INDEX IF NOT EXISTS idx_marcacao_tipo ON marcacao_dia(tipo);

-- Acordos combinados (troca de dia, banco de horas, folga combinada)
CREATE TABLE IF NOT EXISTS acordo (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data TEXT NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('troca','banco_horas','folga','outro')),
  pessoa TEXT,
  detalhes TEXT,
  cumprido INTEGER NOT NULL DEFAULT 0 CHECK (cumprido IN (0,1)),
  criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime'))
);
CREATE INDEX IF NOT EXISTS idx_acordo_data ON acordo(data);
CREATE INDEX IF NOT EXISTS idx_acordo_pendente ON acordo(cumprido, data);

-- Registros de ponto (entrada e saida)
CREATE TABLE IF NOT EXISTS registro_ponto (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data TEXT NOT NULL,                         -- AAAA-MM-DD
  tipo TEXT NOT NULL CHECK (tipo IN ('entrada','saida')),
  horario TEXT NOT NULL,                      -- AAAA-MM-DD HH:MM:SS
  metodo TEXT NOT NULL CHECK (metodo IN ('digital','pin','sem_confirmacao')),
  observacao TEXT,
  criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime'))
);
CREATE INDEX IF NOT EXISTS idx_ponto_data ON registro_ponto(data, tipo);
CREATE INDEX IF NOT EXISTS idx_ponto_horario ON registro_ponto(horario);

-- Feriados personalizados (cidade/empresa); nacionais sao calculados no app
CREATE TABLE IF NOT EXISTS feriado_personalizado (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data TEXT NOT NULL UNIQUE,
  nome TEXT NOT NULL,
  criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime'))
);
CREATE INDEX IF NOT EXISTS idx_feriado_data ON feriado_personalizado(data);
