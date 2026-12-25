-- 02_constraint_tests.sql: ALTER TABLE dhe testet qe duhet te refuzohen
-- Kerkon sql/01_schema.sql. Punon me ose pa te dhenat e seed-it.
--
-- phpMyAdmin (skeda SQL): ekzekutoni pjesen 1, pastaj testet nje nga nje,
-- ne fund pjeset 5 dhe 6. Import nuk pershtatet, sepse ndalet te gabimi i pare.
-- Te gjitha njeheresh, nga folderi dyqani ne terminal:
--   & C:\xampp\mysql\bin\mysql.exe -u root --force -e "source sql/02_constraint_tests.sql"
--
-- Rreshtat e testit kane ID 90001 e lart. Nese ndaleni ne mes, ekzekutoni pjesen 6.
-- Rregulli 6 dhe "se paku nje artikull" i rregullit 2 kontrollohen ne transaksion.

USE dyqani_oltp;

-- ---------------------------------------------------------------------------
-- 1. Te dhenat e vlefshme: te gjitha duhet te pranohen
-- ---------------------------------------------------------------------------

INSERT INTO deget (dege_id, emri, qyteti, adresa) VALUES
  (90001, 'Dega Test 1', 'Prishtine', 'Rruga A'),
  (90002, 'Dega Test 2', 'Prizren', 'Rruga B');

INSERT INTO punonjesit (punonjes_id, dege_id, emri, mbiemri, email, paga, data_punesimit) VALUES
  (90001, 90001, 'Test', 'Shites', 'shites@test.local', 500.00, '2026-01-15');

INSERT INTO klientet (klient_id, emri, mbiemri, email, qyteti) VALUES
  (90001, 'Test', 'Klient', 'klient@test.local', 'Prishtine');

INSERT INTO kategorite (kategori_id, emri) VALUES
  (90001, 'Kategoria Test');

INSERT INTO produktet (produkt_id, kategori_id, emri, sku, cmimi) VALUES
  (90001, 90001, 'Produkti Test 1', 'TEST-90001', 100.00),
  (90002, 90001, 'Produkti Test 2', 'TEST-90002', 50.00);

INSERT INTO furnitoret (furnitor_id, emri, email, shteti) VALUES
  (90001, 'Furnitori Test', 'furnitori@test.local', 'Gjermani');

INSERT INTO stoku (dege_id, produkt_id, sasia) VALUES
  (90001, 90001, 10);

INSERT INTO shitjet (shitje_id, klient_id, punonjes_id, dege_id) VALUES
  (90001, 90001, 90001, 90001);

INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi, zbritja) VALUES
  (90001, 90001, 1, 100.00, 30);

INSERT INTO pagesat (pagese_id, shitje_id, shuma) VALUES
  (90001, 90001, 70.00);

-- ---------------------------------------------------------------------------
-- 2. ALTER TABLE
-- ---------------------------------------------------------------------------

-- Pranohet: shtohet kolona e pikeve te besnikerise me CHECK. Hiqet te pjesa 6.
ALTER TABLE klientet
  ADD COLUMN piket INT NOT NULL DEFAULT 0,
  ADD CONSTRAINT chk_klientet_piket CHECK (piket >= 0);

-- Test 01: kufizimi i ri zbatohet menjehere. Pritet gabimi 4025 (chk_klientet_piket).
UPDATE klientet SET piket = -5 WHERE klient_id = 90001;

-- Test 02: ALTER refuzohet kur te dhenat ekzistuese e shkelin kufizimin. Pritet gabimi 4025.
ALTER TABLE produktet
  ADD CONSTRAINT chk_produktet_test CHECK (cmimi > 100);

-- ---------------------------------------------------------------------------
-- 3. Rregullat e biznesit: cdo komande duhet te refuzohet
-- ---------------------------------------------------------------------------

-- Test 03, rregulli 1: stoku nuk zbret nen zero. Pritet gabimi 4025 (chk_stoku_sasia).
UPDATE stoku SET sasia = sasia - 11 WHERE dege_id = 90001 AND produkt_id = 90001;

-- Test 04, rregulli 1: stoku negativ ne INSERT. Pritet gabimi 4025 (chk_stoku_sasia).
INSERT INTO stoku (dege_id, produkt_id, sasia) VALUES (90002, 90001, -1);

-- Test 05, rregulli 2: sasia zero. Pritet gabimi 4025 (chk_artikujt_shitjes_sasia).
INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi) VALUES
  (90001, 90002, 0, 50.00);

-- Test 06, rregulli 3: cmimi zero. Pritet gabimi 4025 (chk_produktet_cmimi).
INSERT INTO produktet (kategori_id, emri, sku, cmimi) VALUES
  (90001, 'Produkt pa cmim', 'TEST-90003', 0);

-- Test 07, rregulli 3: zbritja mbi 30%. Pritet gabimi 4025 (chk_artikujt_shitjes_zbritja).
INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi, zbritja) VALUES
  (90001, 90002, 1, 50.00, 31);

-- Test 08, rregulli 3: zbritja negative. Pritet gabimi 4025 (chk_artikujt_shitjes_zbritja).
INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi, zbritja) VALUES
  (90001, 90002, 1, 50.00, -1);

-- Test 09, rregulli 4: SKU e perseritur. Pritet gabimi 1062 (uq_produktet_sku).
INSERT INTO produktet (kategori_id, emri, sku, cmimi) VALUES
  (90001, 'Produkt i dyfishte', 'TEST-90001', 20.00);

-- Test 10, rregulli 4: email i perseritur. Pritet gabimi 1062 (uq_klientet_email).
INSERT INTO klientet (emri, mbiemri, email, qyteti) VALUES
  ('Tjeter', 'Klient', 'klient@test.local', 'Peje');

-- Test 11, rregulli 5: shitje ne degen e gabuar. Pritet gabimi 1644 (trg_shitjet_dega_insert).
INSERT INTO shitjet (klient_id, punonjes_id, dege_id) VALUES (90001, 90001, 90002);

-- Test 12, rregulli 5: ndryshimi i deges me vone. Pritet gabimi 1644 (trg_shitjet_dega_update).
UPDATE shitjet SET dege_id = 90002 WHERE shitje_id = 90001;

-- Test 13, rregulli 7: transferim ne te njejten dege. Pritet gabimi 4025 (chk_transferimet_deget).
INSERT INTO transferimet (dega_nga_id, dega_ne_id, produkt_id, punonjes_id, sasia) VALUES
  (90001, 90001, 90001, 90001, 2);

-- ---------------------------------------------------------------------------
-- 4. NOT NULL, vlerat e lejuara dhe celesat e huaj: cdo komande duhet te refuzohet
-- ---------------------------------------------------------------------------

-- Test 14: emri mungon. Pritet gabimi 1048 (NOT NULL).
INSERT INTO klientet (emri, mbiemri, email, qyteti) VALUES
  (NULL, 'Klient', 'paemer@test.local', 'Peje');

-- Test 15: rol i panjohur. Pritet gabimi 4025 (chk_punonjesit_roli).
INSERT INTO punonjesit (dege_id, emri, mbiemri, roli, email, paga, data_punesimit) VALUES
  (90001, 'Test', 'Rol', 'shef', 'shef@test.local', 500.00, '2026-01-15');

-- Test 16: status i panjohur. Pritet gabimi 4025 (chk_shitjet_statusi).
UPDATE shitjet SET statusi = 'ne_pritje' WHERE shitje_id = 90001;

-- Test 17: metode e panjohur. Pritet gabimi 4025 (chk_pagesat_metoda).
INSERT INTO pagesat (shitje_id, shuma, metoda) VALUES (90001, 10.00, 'bitcoin');

-- Test 18: pagese me shume zero. Pritet gabimi 4025 (chk_pagesat_shuma).
INSERT INTO pagesat (shitje_id, shuma) VALUES (90001, 0);

-- Test 19: kategoria nuk ekziston. Pritet gabimi 1452 (fk_produktet_kategorite).
INSERT INTO produktet (kategori_id, emri, sku, cmimi) VALUES
  (99999, 'Produkt pa kategori', 'TEST-90004', 20.00);

-- Test 20: celesi primar i perbere perseritet. Pritet gabimi 1062 (PRIMARY).
INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi) VALUES
  (90001, 90001, 2, 100.00);

-- Test 21: ON DELETE RESTRICT, dega ka punonjes dhe shitje. Pritet gabimi 1451.
DELETE FROM deget WHERE dege_id = 90001;

-- Test 22: ON DELETE RESTRICT, shitja ka pagese. Pritet gabimi 1451 (fk_pagesat_shitjet).
DELETE FROM shitjet WHERE shitje_id = 90001;

-- ---------------------------------------------------------------------------
-- 5. Kontrolli: asnje test nuk e ka ndryshuar databazen
-- ---------------------------------------------------------------------------

-- Pritet: stoku 10, dega 90001, statusi e_papaguar, artikuj 1, pagesa 1.
SELECT
  (SELECT sasia FROM stoku WHERE dege_id = 90001 AND produkt_id = 90001) AS stoku,
  s.dege_id AS dega,
  s.statusi,
  (SELECT COUNT(*) FROM artikujt_shitjes WHERE shitje_id = s.shitje_id) AS artikuj,
  (SELECT COUNT(*) FROM pagesat WHERE shitje_id = s.shitje_id) AS pagesa
FROM shitjet s
WHERE s.shitje_id = 90001;

-- ---------------------------------------------------------------------------
-- 6. Pastrimi: databaza kthehet si pas 01_schema.sql ose seed-it
-- ---------------------------------------------------------------------------

DELETE FROM pagesat WHERE shitje_id = 90001;
DELETE FROM shitjet WHERE shitje_id = 90001;
DELETE FROM stoku WHERE dege_id IN (90001, 90002);
DELETE FROM produktet WHERE produkt_id IN (90001, 90002);
DELETE FROM furnitoret WHERE furnitor_id = 90001;
DELETE FROM kategorite WHERE kategori_id = 90001;
DELETE FROM klientet WHERE klient_id = 90001;
DELETE FROM punonjesit WHERE punonjes_id = 90001;
DELETE FROM deget WHERE dege_id IN (90001, 90002);

ALTER TABLE klientet
  DROP CONSTRAINT IF EXISTS chk_klientet_piket,
  DROP COLUMN IF EXISTS piket;

-- AUTO_INCREMENT kthehet te vlera e pare e lire, qe ID-te e reja te mos nisin nga 90003.
ALTER TABLE deget AUTO_INCREMENT = 1;
ALTER TABLE punonjesit AUTO_INCREMENT = 1;
ALTER TABLE klientet AUTO_INCREMENT = 1;
ALTER TABLE kategorite AUTO_INCREMENT = 1;
ALTER TABLE produktet AUTO_INCREMENT = 1;
ALTER TABLE furnitoret AUTO_INCREMENT = 1;
ALTER TABLE shitjet AUTO_INCREMENT = 1;
ALTER TABLE pagesat AUTO_INCREMENT = 1;
ALTER TABLE transferimet AUTO_INCREMENT = 1;
