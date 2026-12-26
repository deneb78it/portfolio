# Sito personale di Massimo Santo

## Obiettivo
Rifare il sito personale (oggi Joomla su Aruba, da fotografo) come sito di un professionista del software testing.
Lingua di lavoro con Massimo: italiano.

## Come lavorare
- Consolidare una parte alla volta, completa, prima di passare alla successiva. Niente spezzoni.
- Parte attuale: **solo il CV**.
- Il CV sul sito deve essere completo (tutte le esperienze e tutti i punti), in italiano e inglese.
- Il download deve dare il PDF originale.
- Decidere insieme le scelte di tecnologia e design.

## Scelte fatte
- HTML, CSS e JavaScript puri, responsivo.
- Tema grigio scuro; parti di codice in stile VS Code.
- Test con Robot Framework (Browser library).
- Codice su GitHub (repository nuovo e pubblico), pubblicazione su Aruba.

## Stato
- `index.html`, `css/style.css`, `js/cv-data.js` (testi IT/EN), `js/cv.js`, foto in `img/`, PDF in `cv/`.
- La pagina si apre anche con un doppio clic (i dati sono in un file .js, non caricati con fetch).
- `tests/cv.robot`: 3 test, **mai eseguiti**.
- Massimo deve ancora rivedere testi, ordine delle sezioni e grafica.
- Il PDF contiene telefono ed email: decidere se pubblicarlo così prima di caricarlo su GitHub.

## Più avanti
- Pagina "QA Lab" da ripensare (la prima bozza non lo ha convinto). Idea: far vedere i test in esecuzione.
- Pipeline GitHub Actions: test, report, pubblicazione FTPS. Password solo nei Secrets.

## Vecchio sito
- Database esportato e controllato (tabelle attive con prefisso `MS_`, molto spam). Download FTP dei file da completare.
- Al go-live spostare Joomla fuori dalla cartella pubblica; dopo circa 2 settimane eliminarlo con il database.
- Mai mettere nel repository il backup, `configuration.php` o file `.sql`.