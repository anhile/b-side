-- Counters for the limits and budgets. `expires` is in Unix seconds.
CREATE TABLE counters (
  key TEXT PRIMARY KEY,
  value INTEGER NOT NULL,
  expires INTEGER NOT NULL
) WITHOUT ROWID;
CREATE INDEX counters_expires ON counters (expires);

-- Readings by a hash of the words and the mix; never the words.
CREATE TABLE readings (
  key TEXT PRIMARY KEY,
  reading TEXT NOT NULL,
  expires INTEGER NOT NULL
) WITHOUT ROWID;
CREATE INDEX readings_expires ON readings (expires);
