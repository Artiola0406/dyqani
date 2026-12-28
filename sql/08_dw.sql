-- 08_dw.sql: Data Warehouse dyqani_dw (Star Schema)
-- Autore: Rinesa Sallahu
-- Granulariteti: nje rresht ne fakt_shitjet = nje produkt ne nje shitje.
-- Skripti mund te ekzekutohet disa here; nuk i fshin te dhenat.

SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS dyqani_dw
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE dyqani_dw;

-- Dimensioni i kohes: KUR u be shitja. koha_id ne formen 20261225.
CREATE TABLE IF NOT EXISTS dim_koha (
  koha_id INT NOT NULL,
  data DATE NOT NULL,
  dita INT NOT NULL,
  muaji INT NOT NULL,
  tremujori INT NOT NULL,
  viti INT NOT NULL,
  CONSTRAINT pk_dim_koha PRIMARY KEY (koha_id),
  CONSTRAINT uq_dim_koha_data UNIQUE (data)
) ENGINE = InnoDB;

-- Dimensioni i produktit: CKA u shit. Kategoria ruhet ketu (Star, jo Snowflake).
CREATE TABLE IF NOT EXISTS dim_produkti (
  produkt_id INT NOT NULL,
  sku VARCHAR(30) NOT NULL,
  emri VARCHAR(120) NOT NULL,
  kategoria VARCHAR(60) NOT NULL,
  cmimi_blerjes DECIMAL(10, 2) NULL,
  CONSTRAINT pk_dim_produkti PRIMARY KEY (produkt_id)
) ENGINE = InnoDB;

-- Dimensioni i deges: KU u shit.
CREATE TABLE IF NOT EXISTS dim_dega (
  dege_id INT NOT NULL,
  emri VARCHAR(100) NOT NULL,
  qyteti VARCHAR(60) NOT NULL,
  CONSTRAINT pk_dim_dega PRIMARY KEY (dege_id)
) ENGINE = InnoDB;

-- Dimensioni i klientit: KUSH bleu.
CREATE TABLE IF NOT EXISTS dim_klienti (
  klient_id INT NOT NULL,
  emri VARCHAR(50) NOT NULL,
  mbiemri VARCHAR(50) NOT NULL,
  qyteti VARCHAR(60) NOT NULL,
  CONSTRAINT pk_dim_klienti PRIMARY KEY (klient_id)
) ENGINE = InnoDB;

-- Tabela e faktit: numrat qe analizohen.
CREATE TABLE IF NOT EXISTS fakt_shitjet (
  fakt_id INT NOT NULL AUTO_INCREMENT,
  shitje_id INT NOT NULL,
  produkt_id INT NOT NULL,
  koha_id INT NOT NULL,
  dege_id INT NOT NULL,
  klient_id INT NOT NULL,
  sasia INT NOT NULL,
  te_ardhurat DECIMAL(12, 2) NOT NULL COMMENT 'pas zbritjes',
  zbritja DECIMAL(12, 2) NOT NULL COMMENT 'ne euro',
  marzhi DECIMAL(12, 2) NOT NULL COMMENT 'te_ardhurat minus kostoja',
  CONSTRAINT pk_fakt_shitjet PRIMARY KEY (fakt_id),
  -- Nuk lejon dublikime kur ETL ekzekutohet perseri.
  CONSTRAINT uq_fakt_shitje_produkt UNIQUE (shitje_id, produkt_id),
  CONSTRAINT fk_fakt_koha FOREIGN KEY (koha_id) REFERENCES dim_koha (koha_id),
  CONSTRAINT fk_fakt_produkti FOREIGN KEY (produkt_id) REFERENCES dim_produkti (produkt_id),
  CONSTRAINT fk_fakt_dega FOREIGN KEY (dege_id) REFERENCES dim_dega (dege_id),
  CONSTRAINT fk_fakt_klienti FOREIGN KEY (klient_id) REFERENCES dim_klienti (klient_id)
) ENGINE = InnoDB;
