# API dhe Dashboard — Dyqani

## 1. Arkitektura dhe siguria
- **Stack:** Node.js (ESM), Express 5, `mysql2/promise`, `zod`, Chart.js.
- **Baza e të dhënave:** `dyqani_oltp` (MariaDB) me përdoruesin `app_operator@localhost` (privilegje të kufizuara nga `sql/04_users.sql`).
- **Mbrojtje:** pyetje të parametrizuara (`?`), validim me `zod` në middleware dhe kredencialet vetëm në `.env` (i përjashtuar në `.gitignore`).

## 2. Endpoint-et kryesore dhe kodet HTTP
- `GET /health` -> `200 OK` (`{"status":"ok"}`)
- `GET /api/produkte`, `GET /api/produkte/:id`, `POST`, `PUT`, `DELETE`
  - Test i validimit: `GET /api/produkte/abc` -> `400 Bad Request`
  - Test i rekordit që mungon: `GET /api/produkte/999999` -> `404 Not Found`
- `GET /api/kliente`, `GET /api/kliente/:id`, `POST`, `PUT`, `DELETE`
- `POST /api/shitjet` (transaksion me `FOR UPDATE` mbi tabelën `stoku`, `INSERT` në `shitjet` dhe `artikujt_shitjes`)
  - Rasti i suksesshëm: `201 Created` (`shitje_id: 1503`, `totali: 549`, `statusi: "e_papaguar"`)
  - Rasti i mungesës së stokut: `409 Conflict`
- `GET /api/analitika/kpi` & `GET /api/analitika/grafiket` (me filtra `dataNga`, `dataDeri`, `degaId`) -> `200 OK`

## 3. KPI-të dhe 3 gjetje nga Dashboard-i
- **KPI globale (pas testit):** 1,503 shitje | 1,579,625.00 € të ardhura | 1,156.24 € mesatare shporte | 188 klientë aktivë.
1. **Degët me performancën më të lartë:** *Dega Qendra* prin me **510,173.00 €**, e ndjekur nga *Dega Prizren* (**353,966.00 €**), *Dega Mitrovice* (**283,487.00 €**) dhe *Dega Peje* (**241,779.00 €**).
2. **Produktet më të shitura (sipas sasisë):** dominojnë aksesorët me çmim më të ulët si *Kabllo USB-C 2m* (**496** copë), *Logitech M185* (**462**), *Mbrojtese ekrani universale* (**431**) dhe *SanDisk Ultra 128GB* (**388**).
3. **Kategoritë me vlerën më të madhe të të ardhurave:** *Laptope* (**477,909.00 €**) dhe *Telefona* (**458,374.00 €**) gjenerojnë pjesën dërrmuese të qarkullimit, pasuar nga *Audio* (**150,462.00 €**) dhe *Monitore* (**139,711.00 €**).

## 4. Fotot
- ![Dashboard kryesor](foto/dashboard-kryesor.png)
- ![Dashboard me filtra](foto/dashboard-filtra.png)
- ![Testet e API-së](foto/api-testet.png)
