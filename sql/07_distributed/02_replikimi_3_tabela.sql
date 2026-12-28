-- Konfigurimi dhe testet e replikimit per 3 tabela (deget, kategorite, produktet)
-- Nyja 1 (3306, server_id=1) -> Nyja 2 (3307, server_id=2)

-- Ne nyjen primare (3306), pasi te aktivizohet log-bin te my.ini i XAMPP-it:
-- SHOW MASTER STATUS;

-- Ne nyjen dytesore (3307) - pa fjalekalime ne repo:
-- STOP SLAVE;
-- CHANGE MASTER TO
--   MASTER_HOST='127.0.0.1',
--   MASTER_PORT=3306,
--   MASTER_USER='repl_user',
--   MASTER_PASSWORD='<vendose_ne_mjedis_lokal>',
--   MASTER_LOG_FILE='<mysql-bin.xxxxxx>',
--   MASTER_LOG_POS=<pozicioni>;
-- START SLAVE;
-- SHOW SLAVE STATUS\G

-- Testi i ndaljes dhe rifillimit:
-- STOP SLAVE;
-- SELECT SLEEP(2);
-- START SLAVE;
-- SHOW SLAVE STATUS\G
