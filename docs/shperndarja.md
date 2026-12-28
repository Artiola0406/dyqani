# Databaza e shpërndarë — Dyqani

## Çfarë bëmë dhe pse
Konfiguruam nyjën e dytë MariaDB (`3307`), skriptet e fragmentimit dhe rindërtimit, konfigurimin referues të replikimit dhe testet XA te `sql/07_distributed/`, që ngarkesa dhe transaksionet e shpërndara të testohen pa u mbështetur te një instancë e vetme.

## Dy nyjet: porta dhe server_id
| Nyja | Porta | `server_id` | `log_bin` | Roli |
| --- | --- | --- | --- | --- |
| Nyja 1 (XAMPP) | 3306 | 1 | 0 | Primare (`dyqani_oltp`) |
| Nyja 2 (`C:\mariadb_node2`) | 3307 | 2 | 1 | Dytësore / test |

- Foto: `docs/foto/shperndarja-nyjet.png`

## Fragmentimi horizontal, vertikal dhe rindërtimi
- **Horizontal (`shitjet`):** `h1 (dege_id <= 2)` = 818 rreshta, `h2 (dege_id > 2)` = 682 rreshta; rindërtuar me `UNION ALL` = 1500 (përputhet me origjinalen).
- **Vertikal (`produktet`):** ndarje në `produktet_frag_v1` dhe `produktet_frag_v2`; rindërtuar me `JOIN` = 56 rreshta.
- Foto: `docs/foto/shperndarja-fragmentimi.png`

## Replikimi
- Skedari referues: `sql/07_distributed/02_replikimi_3_tabela.sql` (për 3 tabela: `deget`, `kategorite`, `produktet`).
- **Statusi, ndalja dhe rifillimi:** aktivizimi i `log-bin` te primarja (3306) kërkon ndryshim te `my.ini` të XAMPP-it; në raport dokumentohen `SHOW SLAVE STATUS` / `STOP SLAVE` / `START SLAVE` (pa kredenciale).
- Foto: `docs/foto/shperndarja-replikimi.png`

## Transaksionet XA
- **Prepare & Commit:** `tx_dyqani_commit` u shfaq te `XA RECOVER` dhe u konfirmua me `XA COMMIT`.
- **Prepare & Rollback:** `tx_dyqani_rollback` u shfaq te `XA RECOVER` dhe u anulua me `XA ROLLBACK`; `produkt_id = 1` u rikthye te `549.00`.
- **Roli i koordinatorit & kufizimet:** koordinatori menaxhon dy fazat (2PC); rrit vonesën dhe kërkon trajtim të qartë të xid/ndërprerjeve.
- Foto: `docs/foto/shperndarja-xa.png`
