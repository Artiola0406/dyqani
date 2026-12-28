USE dyqani_oltp;

DROP TABLE IF EXISTS shitjet_frag_h1;
DROP TABLE IF EXISTS shitjet_frag_h2;

CREATE TABLE shitjet_frag_h1 LIKE shitjet;
CREATE TABLE shitjet_frag_h2 LIKE shitjet;

INSERT INTO shitjet_frag_h1
SELECT * FROM shitjet WHERE dege_id <= 2;

INSERT INTO shitjet_frag_h2
SELECT * FROM shitjet WHERE dege_id > 2;

SELECT 'origjinale' AS burimi, COUNT(*) AS rreshta FROM shitjet
UNION ALL
SELECT 'h1 (<=2)', COUNT(*) FROM shitjet_frag_h1
UNION ALL
SELECT 'h2 (>2)', COUNT(*) FROM shitjet_frag_h2
UNION ALL
SELECT 'rindertuar (UNION ALL)', COUNT(*)
FROM (
  SELECT * FROM shitjet_frag_h1
  UNION ALL
  SELECT * FROM shitjet_frag_h2
) r;

DROP TABLE IF EXISTS produktet_frag_v1;
DROP TABLE IF EXISTS produktet_frag_v2;

CREATE TABLE produktet_frag_v1 (
  produkt_id INT PRIMARY KEY,
  kategori_id INT NOT NULL,
  emri VARCHAR(150) NOT NULL,
  sku VARCHAR(80) NOT NULL,
  cmimi DECIMAL(10,2) NOT NULL
);

CREATE TABLE produktet_frag_v2 (
  produkt_id INT PRIMARY KEY,
  garancia_muaj INT NOT NULL,
  aktiv TINYINT NOT NULL
);

INSERT INTO produktet_frag_v1
SELECT produkt_id, kategori_id, emri, sku, cmimi FROM produktet;

INSERT INTO produktet_frag_v2
SELECT produkt_id, garancia_muaj, aktiv FROM produktet;

SELECT COUNT(*) AS rreshta_te_rindertuara_v
FROM produktet_frag_v1 v1
JOIN produktet_frag_v2 v2 ON v2.produkt_id = v1.produkt_id;
