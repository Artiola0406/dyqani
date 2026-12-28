-- 03_queries.sql: nje VIEW, 12 pyetje biznesi, INSERT, UPDATE dhe DELETE
-- Kerkon sql/01_schema.sql dhe node seed/seed.js.
--
-- phpMyAdmin: klikoni dyqani_oltp majtas, pastaj skeda SQL. Ekzekutoni pjesen 1,
-- pastaj pyetjet nje nga nje. Punon edhe Import, me te gjitha rezultatet njeheresh.
-- Shitjet e anuluara nuk hyjne ne te ardhura: statusi <> 'e_anuluar'.

USE dyqani_oltp;

-- ---------------------------------------------------------------------------
-- 1. VIEW: totali dhe pagesat e cdo shitjeje
-- ---------------------------------------------------------------------------

-- Pagesat mblidhen me nenpyetje, sepse JOIN me dy tabela 1:N do t'i shumefishonte shumat.
CREATE OR REPLACE VIEW v_shitjet_totali AS
SELECT
  s.shitje_id,
  s.klient_id,
  s.punonjes_id,
  s.dege_id,
  s.data_shitjes,
  s.statusi,
  ROUND(SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)), 2) AS totali,
  (SELECT COALESCE(SUM(p.shuma), 0) FROM pagesat p WHERE p.shitje_id = s.shitje_id) AS paguar
FROM shitjet s
INNER JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
GROUP BY s.shitje_id, s.klient_id, s.punonjes_id, s.dege_id, s.data_shitjes, s.statusi;

-- Perdorimi i VIEW: shitjet sipas statusit.
SELECT statusi, COUNT(*) AS shitje, SUM(totali) AS totali, SUM(paguar) AS paguar
FROM v_shitjet_totali
GROUP BY statusi
ORDER BY shitje DESC;

-- ---------------------------------------------------------------------------
-- 2. Dymbedhjete pyetjet
-- ---------------------------------------------------------------------------

-- Pyetja 01, filtrim dhe renditje: cilat produkte aktive kushtojne mbi 800 euro?
SELECT sku, emri, cmimi, garancia_muaj
FROM produktet
WHERE aktiv = 1 AND cmimi > 800
ORDER BY cmimi DESC;

-- Pyetja 02, INNER JOIN me 4 tabela: cilat jane 10 shitjet e fundit?
SELECT
  s.shitje_id,
  s.data_shitjes,
  CONCAT(k.emri, ' ', k.mbiemri) AS klienti,
  CONCAT(p.emri, ' ', p.mbiemri) AS shitesi,
  d.emri AS dega,
  s.statusi
FROM shitjet s
INNER JOIN klientet k ON k.klient_id = s.klient_id
INNER JOIN punonjesit p ON p.punonjes_id = s.punonjes_id
INNER JOIN deget d ON d.dege_id = s.dege_id
ORDER BY s.data_shitjes DESC, s.shitje_id DESC
LIMIT 10;

-- Pyetja 03, INNER JOIN me 3 tabela: cfare duhet furnizuar, sepse stoku eshte nen minimum?
SELECT d.emri AS dega, p.emri AS produkti, st.sasia, st.sasia_minimale
FROM stoku st
INNER JOIN deget d ON d.dege_id = st.dege_id
INNER JOIN produktet p ON p.produkt_id = st.produkt_id
WHERE st.sasia < st.sasia_minimale AND p.aktiv = 1
ORDER BY d.emri, st.sasia, p.emri;

-- Pyetja 04, LEFT JOIN: cilet kliente te regjistruar nuk kane blere asnjehere?
SELECT k.klient_id, k.emri, k.mbiemri, k.email, k.qyteti
FROM klientet k
LEFT JOIN shitjet s ON s.klient_id = k.klient_id
WHERE s.shitje_id IS NULL
ORDER BY k.klient_id;

-- Pyetja 05, LEFT JOIN: cilat produkte nuk jane shitur asnjehere?
SELECT p.produkt_id, p.sku, p.emri, p.cmimi, p.aktiv
FROM produktet p
LEFT JOIN artikujt_shitjes a ON a.produkt_id = p.produkt_id
WHERE a.shitje_id IS NULL
ORDER BY p.produkt_id;

-- Pyetja 06, GROUP BY: si ecin te ardhurat sipas muajit dhe deges? (nevoja e analizes 1)
SELECT
  DATE_FORMAT(s.data_shitjes, '%Y-%m') AS muaji,
  d.emri AS dega,
  COUNT(DISTINCT s.shitje_id) AS shitje,
  ROUND(SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)), 2) AS te_ardhurat
FROM shitjet s
INNER JOIN deget d ON d.dege_id = s.dege_id
INNER JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
WHERE s.statusi <> 'e_anuluar'
GROUP BY DATE_FORMAT(s.data_shitjes, '%Y-%m'), d.dege_id, d.emri
ORDER BY muaji, te_ardhurat DESC;

-- Pyetja 07, GROUP BY dhe HAVING: cilet punonjes kane sjelle mbi 100 000 euro?
SELECT
  p.punonjes_id,
  CONCAT(p.emri, ' ', p.mbiemri) AS punonjesi,
  d.emri AS dega,
  COUNT(DISTINCT s.shitje_id) AS shitje,
  ROUND(SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)), 2) AS te_ardhurat
FROM punonjesit p
INNER JOIN deget d ON d.dege_id = p.dege_id
INNER JOIN shitjet s ON s.punonjes_id = p.punonjes_id
INNER JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
WHERE s.statusi <> 'e_anuluar'
GROUP BY p.punonjes_id, p.emri, p.mbiemri, d.emri
HAVING te_ardhurat > 100000
ORDER BY te_ardhurat DESC;

-- Pyetja 08, GROUP BY dhe LIMIT: cilat jane 10 produktet me te shitura? (nevoja e analizes 2)
SELECT
  p.emri AS produkti,
  c.emri AS kategoria,
  SUM(a.sasia) AS cope,
  ROUND(SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)), 2) AS te_ardhurat
FROM artikujt_shitjes a
INNER JOIN shitjet s ON s.shitje_id = a.shitje_id
INNER JOIN produktet p ON p.produkt_id = a.produkt_id
INNER JOIN kategorite c ON c.kategori_id = p.kategori_id
WHERE s.statusi <> 'e_anuluar'
GROUP BY p.produkt_id, p.emri, c.emri
ORDER BY cope DESC, te_ardhurat DESC
LIMIT 10;

-- Pyetja 09, nenpyetje ne SELECT: sa perqind te te ardhurave sjell cdo kategori?
SELECT
  c.emri AS kategoria,
  ROUND(SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)), 2) AS te_ardhurat,
  ROUND(
    100 * SUM(a.sasia * a.cmimi_njesi * (1 - a.zbritja / 100)) /
    (SELECT SUM(totali) FROM v_shitjet_totali WHERE statusi <> 'e_anuluar'),
    2
  ) AS perqindja
FROM artikujt_shitjes a
INNER JOIN shitjet s ON s.shitje_id = a.shitje_id
INNER JOIN produktet p ON p.produkt_id = a.produkt_id
INNER JOIN kategorite c ON c.kategori_id = p.kategori_id
WHERE s.statusi <> 'e_anuluar'
GROUP BY c.kategori_id, c.emri
ORDER BY te_ardhurat DESC;

-- Pyetja 10, nenpyetje e lidhur: cilat produkte jane me te shtrenjta se mesatarja e kategorise?
SELECT c.emri AS kategoria, p.emri AS produkti, p.cmimi
FROM produktet p
INNER JOIN kategorite c ON c.kategori_id = p.kategori_id
WHERE p.aktiv = 1
  AND p.cmimi > (
    SELECT AVG(p2.cmimi)
    FROM produktet p2
    WHERE p2.kategori_id = p.kategori_id AND p2.aktiv = 1
  )
ORDER BY c.emri, p.cmimi DESC;

-- Pyetja 11, VIEW dhe nenpyetje ne HAVING: cilet kliente shpenzojne mbi dyfishin e mesatares?
SELECT
  k.klient_id,
  CONCAT(k.emri, ' ', k.mbiemri) AS klienti,
  k.qyteti,
  COUNT(*) AS blerje,
  SUM(v.totali) AS shpenzuar
FROM v_shitjet_totali v
INNER JOIN klientet k ON k.klient_id = v.klient_id
WHERE v.statusi <> 'e_anuluar'
GROUP BY k.klient_id, k.emri, k.mbiemri, k.qyteti
HAVING shpenzuar > 2 * (
  SELECT SUM(totali) / COUNT(DISTINCT klient_id)
  FROM v_shitjet_totali
  WHERE statusi <> 'e_anuluar'
)
ORDER BY shpenzuar DESC;

-- Pyetja 12, VIEW dhe INNER JOIN: cilat 10 shitje te papaguara kane borxhin me te madh?
SELECT
  v.shitje_id,
  DATE(v.data_shitjes) AS data,
  CONCAT(k.emri, ' ', k.mbiemri) AS klienti,
  k.telefoni,
  v.totali,
  v.paguar,
  v.totali - v.paguar AS borxhi
FROM v_shitjet_totali v
INNER JOIN klientet k ON k.klient_id = v.klient_id
WHERE v.statusi = 'e_papaguar'
ORDER BY borxhi DESC, v.shitje_id
LIMIT 10;

-- ---------------------------------------------------------------------------
-- 3. INSERT, UPDATE dhe DELETE vecmas, mbi nje klient prove
-- ---------------------------------------------------------------------------

-- INSERT: klienti i ri. Pritet: 1 rresht i shtuar.
INSERT INTO klientet (emri, mbiemri, email, telefoni, qyteti) VALUES
  ('Klient', 'Prove', 'klient.prove@example.com', '+383 44 000 999', 'Prishtine');

-- Pritet: 1 rresht, qyteti Prishtine.
SELECT emri, mbiemri, email, telefoni, qyteti
FROM klientet
WHERE email = 'klient.prove@example.com';

-- UPDATE: klienti nderron qytetin. Pritet: 1 rresht i ndryshuar.
UPDATE klientet
SET qyteti = 'Prizren'
WHERE email = 'klient.prove@example.com';

-- Pritet: 1 rresht, qyteti Prizren.
SELECT emri, mbiemri, email, telefoni, qyteti
FROM klientet
WHERE email = 'klient.prove@example.com';

-- DELETE: klienti nuk ka shitje, prandaj fshihet. Pritet: 1 rresht i fshire.
DELETE FROM klientet
WHERE email = 'klient.prove@example.com';

-- Pritet: 200, numri i klienteve kthehet si pas seed-it.
SELECT COUNT(*) AS kliente
FROM klientet;
