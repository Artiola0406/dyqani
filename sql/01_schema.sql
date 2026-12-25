-- 01_schema.sql: databaza operative dyqani_oltp (12 tabela InnoDB)
-- KUJDES: skripti e fshin databazen dhe e krijon nga e para.
-- Pas importit ekzekutoni perseri: node seed/seed.js
 
SET NAMES utf8mb4;
 
DROP DATABASE IF EXISTS dyqani_oltp;
 
CREATE DATABASE dyqani_oltp
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
 
USE dyqani_oltp;
 
-- XAMPP nuk e ka te ndezur STRICT mode: aty UNSIGNED e kthen -1 ne 0 dhe ENUM
-- e ruan vleren e gabuar si tekst bosh. Prandaj perdorim INT dhe VARCHAR me CHECK.
 
-- ---------------------------------------------------------------------------
-- Tabelat baze
-- ---------------------------------------------------------------------------
 
CREATE TABLE deget (
  dege_id INT NOT NULL AUTO_INCREMENT,
  emri VARCHAR(100) NOT NULL,
  qyteti VARCHAR(60) NOT NULL,
  adresa VARCHAR(150) NOT NULL,
  telefoni VARCHAR(20) NULL,
  CONSTRAINT pk_deget PRIMARY KEY (dege_id)
) ENGINE = InnoDB;
 
CREATE TABLE punonjesit (
  punonjes_id INT NOT NULL AUTO_INCREMENT,
  dege_id INT NOT NULL,
  emri VARCHAR(50) NOT NULL,
  mbiemri VARCHAR(50) NOT NULL,
  roli VARCHAR(20) NOT NULL DEFAULT 'shites',
  email VARCHAR(120) NOT NULL,
  paga DECIMAL(10, 2) NOT NULL,
  data_punesimit DATE NOT NULL,
  CONSTRAINT pk_punonjesit PRIMARY KEY (punonjes_id),
  CONSTRAINT uq_punonjesit_email UNIQUE (email),
  CONSTRAINT fk_punonjesit_deget FOREIGN KEY (dege_id)
    REFERENCES deget (dege_id) ON DELETE RESTRICT,
  CONSTRAINT chk_punonjesit_roli CHECK (roli IN ('administrator', 'menaxher', 'shites')),
  CONSTRAINT chk_punonjesit_paga CHECK (paga > 0)
) ENGINE = InnoDB;
 
-- Rregulli 4: email-i i klientit eshte unik.
CREATE TABLE klientet (
  klient_id INT NOT NULL AUTO_INCREMENT,
  emri VARCHAR(50) NOT NULL,
  mbiemri VARCHAR(50) NOT NULL,
  email VARCHAR(120) NOT NULL,
  telefoni VARCHAR(20) NULL,
  qyteti VARCHAR(60) NOT NULL,
  data_regjistrimit DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_klientet PRIMARY KEY (klient_id),
  CONSTRAINT uq_klientet_email UNIQUE (email)
) ENGINE = InnoDB;
 
CREATE TABLE kategorite (
  kategori_id INT NOT NULL AUTO_INCREMENT,
  emri VARCHAR(60) NOT NULL,
  CONSTRAINT pk_kategorite PRIMARY KEY (kategori_id),
  CONSTRAINT uq_kategorite_emri UNIQUE (emri)
) ENGINE = InnoDB;
 
-- Rregulli 3: cmimi mbi zero. Rregulli 4: SKU unike.
CREATE TABLE produktet (
  produkt_id INT NOT NULL AUTO_INCREMENT,
  kategori_id INT NOT NULL,
  emri VARCHAR(120) NOT NULL,
  sku VARCHAR(30) NOT NULL,
  cmimi DECIMAL(10, 2) NOT NULL,
  garancia_muaj INT NOT NULL DEFAULT 12,
  aktiv TINYINT(1) NOT NULL DEFAULT 1,
  CONSTRAINT pk_produktet PRIMARY KEY (produkt_id),
  CONSTRAINT uq_produktet_sku UNIQUE (sku),
  CONSTRAINT fk_produktet_kategorite FOREIGN KEY (kategori_id)
    REFERENCES kategorite (kategori_id) ON DELETE RESTRICT,
  CONSTRAINT chk_produktet_cmimi CHECK (cmimi > 0),
  CONSTRAINT chk_produktet_garancia CHECK (garancia_muaj >= 0),
  CONSTRAINT chk_produktet_aktiv CHECK (aktiv IN (0, 1))
) ENGINE = InnoDB;
 
CREATE TABLE furnitoret (
  furnitor_id INT NOT NULL AUTO_INCREMENT,
  emri VARCHAR(100) NOT NULL,
  email VARCHAR(120) NOT NULL,
  shteti VARCHAR(60) NOT NULL,
  CONSTRAINT pk_furnitoret PRIMARY KEY (furnitor_id),
  CONSTRAINT uq_furnitoret_email UNIQUE (email)
) ENGINE = InnoDB;
 
-- ---------------------------------------------------------------------------
-- Tabelat ndermjetese (M:N) dhe proceset
-- ---------------------------------------------------------------------------
 
-- M:N mes produkteve dhe furnitoreve.
CREATE TABLE produkt_furnitor (
  produkt_id INT NOT NULL,
  furnitor_id INT NOT NULL,
  cmimi_blerjes DECIMAL(10, 2) NOT NULL,
  afati_dites INT NOT NULL DEFAULT 7,
  CONSTRAINT pk_produkt_furnitor PRIMARY KEY (produkt_id, furnitor_id),
  CONSTRAINT fk_produkt_furnitor_produktet FOREIGN KEY (produkt_id)
    REFERENCES produktet (produkt_id) ON DELETE CASCADE,
  CONSTRAINT fk_produkt_furnitor_furnitoret FOREIGN KEY (furnitor_id)
    REFERENCES furnitoret (furnitor_id) ON DELETE CASCADE,
  CONSTRAINT chk_produkt_furnitor_cmimi CHECK (cmimi_blerjes > 0),
  CONSTRAINT chk_produkt_furnitor_afati CHECK (afati_dites >= 0)
) ENGINE = InnoDB;
 
-- M:N mes degeve dhe produkteve. Rregulli 1: stoku nuk mund te jete negativ.
CREATE TABLE stoku (
  dege_id INT NOT NULL,
  produkt_id INT NOT NULL,
  sasia INT NOT NULL DEFAULT 0,
  sasia_minimale INT NOT NULL DEFAULT 5,
  CONSTRAINT pk_stoku PRIMARY KEY (dege_id, produkt_id),
  CONSTRAINT fk_stoku_deget FOREIGN KEY (dege_id)
    REFERENCES deget (dege_id) ON DELETE RESTRICT,
  CONSTRAINT fk_stoku_produktet FOREIGN KEY (produkt_id)
    REFERENCES produktet (produkt_id) ON DELETE RESTRICT,
  CONSTRAINT chk_stoku_sasia CHECK (sasia >= 0),
  CONSTRAINT chk_stoku_sasia_minimale CHECK (sasia_minimale >= 0)
) ENGINE = InnoDB;
 
-- dege_id ruhet te shitja, sepse punonjesi mund te kaloje me vone ne dege tjeter.
CREATE TABLE shitjet (
  shitje_id INT NOT NULL AUTO_INCREMENT,
  klient_id INT NOT NULL,
  punonjes_id INT NOT NULL,
  dege_id INT NOT NULL,
  data_shitjes DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  statusi VARCHAR(20) NOT NULL DEFAULT 'e_papaguar',
  CONSTRAINT pk_shitjet PRIMARY KEY (shitje_id),
  CONSTRAINT fk_shitjet_klientet FOREIGN KEY (klient_id)
    REFERENCES klientet (klient_id) ON DELETE RESTRICT,
  CONSTRAINT fk_shitjet_punonjesit FOREIGN KEY (punonjes_id)
    REFERENCES punonjesit (punonjes_id) ON DELETE RESTRICT,
  CONSTRAINT fk_shitjet_deget FOREIGN KEY (dege_id)
    REFERENCES deget (dege_id) ON DELETE RESTRICT,
  CONSTRAINT chk_shitjet_statusi CHECK (statusi IN ('e_papaguar', 'e_paguar', 'e_anuluar'))
) ENGINE = InnoDB;
 
-- M:N mes shitjeve dhe produkteve. Rregullat 2 dhe 3: sasia mbi zero, zbritja 0-30%.
-- cmimi_njesi ruhet ketu, sepse cmimi i produktit ndryshon me kohe.
CREATE TABLE artikujt_shitjes (
  shitje_id INT NOT NULL,
  produkt_id INT NOT NULL,
  sasia INT NOT NULL,
  cmimi_njesi DECIMAL(10, 2) NOT NULL,
  zbritja DECIMAL(5, 2) NOT NULL DEFAULT 0 COMMENT 'ne perqindje, nga 0 deri ne 30',
  CONSTRAINT pk_artikujt_shitjes PRIMARY KEY (shitje_id, produkt_id),
  CONSTRAINT fk_artikujt_shitjes_shitjet FOREIGN KEY (shitje_id)
    REFERENCES shitjet (shitje_id) ON DELETE CASCADE,
  CONSTRAINT fk_artikujt_shitjes_produktet FOREIGN KEY (produkt_id)
    REFERENCES produktet (produkt_id) ON DELETE RESTRICT,
  CONSTRAINT chk_artikujt_shitjes_sasia CHECK (sasia > 0),
  CONSTRAINT chk_artikujt_shitjes_cmimi CHECK (cmimi_njesi > 0),
  CONSTRAINT chk_artikujt_shitjes_zbritja CHECK (zbritja BETWEEN 0 AND 30)
) ENGINE = InnoDB;
 
CREATE TABLE pagesat (
  pagese_id INT NOT NULL AUTO_INCREMENT,
  shitje_id INT NOT NULL,
  shuma DECIMAL(10, 2) NOT NULL,
  metoda VARCHAR(20) NOT NULL DEFAULT 'kesh',
  data_pageses DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_pagesat PRIMARY KEY (pagese_id),
  CONSTRAINT fk_pagesat_shitjet FOREIGN KEY (shitje_id)
    REFERENCES shitjet (shitje_id) ON DELETE RESTRICT,
  CONSTRAINT chk_pagesat_shuma CHECK (shuma > 0),
  CONSTRAINT chk_pagesat_metoda CHECK (metoda IN ('kesh', 'karte', 'transferte'))
) ENGINE = InnoDB;
 
-- Rregulli 7: stoku transferohet vetem mes dy degeve te ndryshme.
CREATE TABLE transferimet (
  transferim_id INT NOT NULL AUTO_INCREMENT,
  dega_nga_id INT NOT NULL,
  dega_ne_id INT NOT NULL,
  produkt_id INT NOT NULL,
  punonjes_id INT NOT NULL,
  sasia INT NOT NULL,
  data_transferimit DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_transferimet PRIMARY KEY (transferim_id),
  CONSTRAINT fk_transferimet_dega_nga FOREIGN KEY (dega_nga_id)
    REFERENCES deget (dege_id) ON DELETE RESTRICT,
  CONSTRAINT fk_transferimet_dega_ne FOREIGN KEY (dega_ne_id)
    REFERENCES deget (dege_id) ON DELETE RESTRICT,
  CONSTRAINT fk_transferimet_produktet FOREIGN KEY (produkt_id)
    REFERENCES produktet (produkt_id) ON DELETE RESTRICT,
  CONSTRAINT fk_transferimet_punonjesit FOREIGN KEY (punonjes_id)
    REFERENCES punonjesit (punonjes_id) ON DELETE RESTRICT,
  CONSTRAINT chk_transferimet_deget CHECK (dega_nga_id <> dega_ne_id),
  CONSTRAINT chk_transferimet_sasia CHECK (sasia > 0)
) ENGINE = InnoDB;
 
-- ---------------------------------------------------------------------------
-- Rregulli 5: punonjesi shet vetem ne degen ku punon
-- ---------------------------------------------------------------------------
 
DELIMITER $$
 
CREATE TRIGGER trg_shitjet_dega_insert
BEFORE INSERT ON shitjet
FOR EACH ROW
BEGIN
  IF NEW.dege_id <> (SELECT dege_id FROM punonjesit WHERE punonjes_id = NEW.punonjes_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Punonjesi mund te shese vetem ne degen ku punon';
  END IF;
END$$
 
-- Kontrollohet vetem kur ndryshon dega ose punonjesi, qe statusi i nje shitjeje
-- te vjeter te ndryshohet edhe pasi punonjesi ka kaluar ne dege tjeter.
CREATE TRIGGER trg_shitjet_dega_update
BEFORE UPDATE ON shitjet
FOR EACH ROW
BEGIN
  IF (NEW.dege_id <> OLD.dege_id OR NEW.punonjes_id <> OLD.punonjes_id)
    AND NEW.dege_id <> (SELECT dege_id FROM punonjesit WHERE punonjes_id = NEW.punonjes_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Punonjesi mund te shese vetem ne degen ku punon';
  END IF;
END$$
 
DELIMITER ;
 