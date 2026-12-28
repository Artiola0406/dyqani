-- 04_users.sql: perdoruesit e databazes, GRANT, SHOW GRANTS dhe veprimet e refuzuara
-- Kerkon sql/01_schema.sql. Mund te perseritet.
--
-- phpMyAdmin: klikoni dyqani_oltp majtas, pastaj Import. Nga faqja kryesore
-- shfaqet njoftimi #1046, edhe pse komandat kryhen.
--
-- Fjalekalimet ketu jane vetem shembuj per kompjuterin lokal, sepse skedari shkon ne Git.
-- Per ta nderruar: ALTER USER 'app_operator'@'localhost' IDENTIFIED BY 'fjalekalimi_juaj';
-- Vlera e vertete shkruhet vetem te .env (DB_PASSWORD), qe nuk shkon ne Git.

USE dyqani_oltp;

-- ---------------------------------------------------------------------------
-- 1. Krijimi i perdoruesve: lidhen vetem nga i njejti kompjuter
-- ---------------------------------------------------------------------------

DROP USER IF EXISTS 'app_operator'@'localhost';
DROP USER IF EXISTS 'app_lexues'@'localhost';

CREATE USER 'app_operator'@'localhost' IDENTIFIED BY 'ndryshoje_operator';
CREATE USER 'app_lexues'@'localhost' IDENTIFIED BY 'ndryshoje_lexues';

-- ---------------------------------------------------------------------------
-- 2. Privilegjet: secili merr vetem ato qe i duhen
-- ---------------------------------------------------------------------------

-- Operatori (API-ja): lexon, shton dhe ndryshon. Fshin vetem produkte dhe kliente (CRUD).
-- Shitjet dhe pagesat nuk fshihen, shitja behet e_anuluar.
GRANT SELECT, INSERT, UPDATE ON dyqani_oltp.* TO 'app_operator'@'localhost';
GRANT DELETE ON dyqani_oltp.produktet TO 'app_operator'@'localhost';
GRANT DELETE ON dyqani_oltp.klientet TO 'app_operator'@'localhost';
GRANT SELECT ON dyqani_dw.* TO 'app_operator'@'localhost';

-- Lexuesi (menaxheri, raportet): vetem lexon.
GRANT SELECT ON dyqani_oltp.* TO 'app_lexues'@'localhost';

-- ---------------------------------------------------------------------------
-- 3. Kontrolli i privilegjeve
-- ---------------------------------------------------------------------------

-- Pritet: 5 rreshta (USAGE, SELECT/INSERT/UPDATE, SELECT te dyqani_dw dhe dy DELETE).
SHOW GRANTS FOR 'app_operator'@'localhost';

-- Pritet: 2 rreshta (USAGE dhe SELECT).
SHOW GRANTS FOR 'app_lexues'@'localhost';

-- ---------------------------------------------------------------------------
-- 4. Veprimet e refuzuara: vetem ne terminal, sepse phpMyAdmin lidhet si root
-- ---------------------------------------------------------------------------

-- Test 01, lexuesi lexon. Pritet: 1500.
--   & C:\xampp\mysql\bin\mysql.exe -u app_lexues -pndryshoje_lexues dyqani_oltp -e "SELECT COUNT(*) FROM shitjet"
--
-- Test 02, lexuesi nuk ndryshon. Pritet gabimi 1142 (UPDATE command denied).
--   & C:\xampp\mysql\bin\mysql.exe -u app_lexues -pndryshoje_lexues dyqani_oltp -e "UPDATE produktet SET cmimi = 1 WHERE produkt_id = 1"
--
-- Test 03, operatori nuk fshin pagesa. Pritet gabimi 1142 (DELETE command denied).
--   & C:\xampp\mysql\bin\mysql.exe -u app_operator -pndryshoje_operator dyqani_oltp -e "DELETE FROM pagesat WHERE pagese_id = 1"
--
-- Test 04, operatori nuk ndryshon skemen. Pritet gabimi 1142 (DROP command denied).
--   & C:\xampp\mysql\bin\mysql.exe -u app_operator -pndryshoje_operator dyqani_oltp -e "DROP TABLE pagesat"
