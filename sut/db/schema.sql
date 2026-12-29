-- One card per visitor or test run. No real data: see docs/sut.md, section 6.
CREATE TABLE cards (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  session_hash  CHAR(64)      NOT NULL UNIQUE,
  token         VARCHAR(40)   NOT NULL UNIQUE,
  masked_number VARCHAR(19)   NOT NULL,
  holder        VARCHAR(60)   NOT NULL,
  status        ENUM('active','blocked') NOT NULL DEFAULT 'active',
  status_reason VARCHAR(200)  NULL,
  current_limit DECIMAL(10,2) NOT NULL,
  fault         TINYINT(1)    NOT NULL DEFAULT 0,
  test_seed     INT UNSIGNED  NULL,
  test_now      DATETIME      NULL,
  last_seen     DATETIME      NOT NULL,
  INDEX (last_seen)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE expenses (
  id        INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  card_id   INT UNSIGNED  NOT NULL,
  merchant  VARCHAR(80)   NOT NULL,
  spent_at  DATETIME      NOT NULL,
  amount    DECIMAL(10,2) NOT NULL,
  currency  CHAR(3)       NOT NULL,
  value_eur DECIMAL(10,2) NOT NULL,
  INDEX (card_id, spent_at),
  FOREIGN KEY (card_id) REFERENCES cards (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
