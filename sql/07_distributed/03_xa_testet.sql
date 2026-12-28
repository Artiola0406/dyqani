USE dyqani_oltp;

-- Skenari A: XA COMMIT
XA START 'tx_dyqani_commit';
UPDATE produktet SET cmimi = cmimi + 1 WHERE produkt_id = 1;
XA END 'tx_dyqani_commit';
XA PREPARE 'tx_dyqani_commit';
XA RECOVER;
XA COMMIT 'tx_dyqani_commit';

-- Skenari B: XA ROLLBACK
XA START 'tx_dyqani_rollback';
UPDATE produktet SET cmimi = cmimi + 100 WHERE produkt_id = 1;
XA END 'tx_dyqani_rollback';
XA PREPARE 'tx_dyqani_rollback';
XA RECOVER;
XA ROLLBACK 'tx_dyqani_rollback';

-- Kthimi i cmimit origjinal te produktit 1 (per pastrim)
UPDATE produktet SET cmimi = cmimi - 1 WHERE produkt_id = 1;
SELECT produkt_id, cmimi FROM produktet WHERE produkt_id = 1;
