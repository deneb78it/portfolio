// All the CV texts. Each pair is [Italian, English].
const CV = {
  ui: {
    role: ["Professionista Software QA & Testing | Project Manager | ISTQB Certified Tester", "Software QA & Testing Professional | Project Manager | ISTQB Certified Tester"],
    download: ["Scarica il CV originale (PDF, in inglese)", "Download CV (PDF)"],
    profile: ["Profilo", "Profile"],
    skills: ["Competenze distintive", "Value added skills"],
    experience: ["Esperienza", "Experience"],
    count: ["esperienze", "roles"],
    all: ["Tutte", "All"],
    education: ["Formazione e certificazioni", "Education and professional development"],
    tools: ["Competenze tecniche", "Technical skillsets"],
    languages: ["Lingue", "Languages"],
    demo: ["Come testo: la demo", "How I test: the demo"],
    demoOpen: ["Apri la demo", "Open the demo"],
    demoRuns: ["Vedi i risultati dei test", "See the test results"],
    demoCode: ["Codice su GitHub", "Code on GitHub"]
  },
  demo: {
    intro: ["Ho costruito una piccola applicazione per gestire una carta di pagamento, con dati finti, per mostrare come lavoro. Gli stessi test girano in due modi: sull'applicazione corretta, dove devono passare, e con difetti inseriti apposta, dove devono trovarli.",
            "I built a small application to manage a payment card, with fake data, to show how I work. The same tests run in two ways: on the correct application, where they must pass, and with defects inserted on purpose, where they must find them."],
    steps: [
      ["Requisiti: ogni regola dell'applicazione ha un codice, e ogni test indica quali regole verifica.", "Requirements: every rule of the application has an ID, and every test states which rules it verifies."],
      ["Applicazione: puoi provarla. Il pulsante \"Insert faults\" attiva i difetti.", "Application: you can try it. The \"Insert faults\" button turns the defects on."],
      ["Test: Robot Framework li esegue su GitHub Actions, su una copia pulita dell'applicazione.", "Tests: Robot Framework runs them on GitHub Actions, on a clean copy of the application."],
      ["Risultati: per ogni modalità trovi l'ultima esecuzione, con il report completo.", "Results: for each mode you can see the latest run, with the full report."]
    ]
  },
  profile: [
    "Una storia di lanci di prodotti e progetti portati al successo, eliminando costi e problemi successivi al rilascio grazie a procedure di test e validazione affidabili e accurate. Competenze tecniche avanzate a supporto di Quality Assurance, sviluppo di programmi di test e Project Management con team remoti e organizzazioni globali. Spiccate capacità di comunicazione in italiano e inglese, alla base del coordinamento dei team, della gestione degli stakeholder e della creazione ed erogazione del supporto agli utenti dopo l'implementazione. L'esperienza in team internazionali e multiculturali permette di tradurre User Story e requisiti per gruppi di sviluppo cross-funzionali, guidando la relazione con gli stakeholder.",
    "A history of leading successful product and project launches and the elimination of post deployment costs and issues through creating reliable and accurate testing and validation procedures. Advanced technical skillsets support an ability to drive enhanced Quality Assurance, testing program development and Project Management across remote teams and global organizations. Heightened Italian and English communication skills which underpin impactful team coordination and stakeholder management and the creation and delivery of post-implementation user support. A breadth of cross-cultural and international team experience defines a capacity to effect the translation of User Stories and requirements to cross-functional development groups while driving stakeholder relationship management initiatives."],
  skills: ["Automated Testing","Agile Project Management","Quality Assurance","Test Plan Design","Scrum","Product Development","Release Planning","Team Management","Requirements Analysis","Defect Analysis","Strategic Planning","Agile","Test Tool Selection","Team Coaching & Mentorship","Software Testing","Regression Testing","Kanban","Project Management","Customer Engagement","Vendor Relations","SDLC"],
  jobs: [
    { company: "Fincons · Lugano, Switzerland", title: "Digital Payments QA Lead", period: ["Novembre 2025 – oggi", "November 2025 – Present"],
      tags: ["Automation","Robot Framework","API","Database","Agile","UAT"],
      intro: ["Consulenza di Quality Assurance in un importante contesto di servizi finanziari, a supporto del rilascio di soluzioni di pagamento digitale e valutazione del credito. Lavoro con team Agile distribuiti per garantire la qualità del software lungo tutto il ciclo di sviluppo.",
              "Providing Quality Assurance consultancy services within a leading financial services environment, supporting the delivery of digital payment and credit assessment solutions. Working across distributed Agile teams to ensure software quality throughout the development lifecycle."],
      points: [
        ["Analisi dei requisiti di business e funzionali, definizione di strategie di test e obiettivi di qualità.", "Analyse business and functional requirements, defining test strategies and quality objectives."],
        ["Pianificazione e coordinamento delle attività QA tra più team, a supporto di rilasci di successo.", "Plan and coordinate QA activities across multiple teams, supporting successful product releases."],
        ["Test API, di integrazione ed end-to-end su servizi REST e SOAP.", "Conduct API, integration and end-to-end testing across REST and SOAP services."],
        ["Guida e supporto delle attività di UAT con stakeholder interni e fornitori esterni.", "Lead and support UAT activities involving internal stakeholders and external vendors."],
        ["Validazione dei dati e troubleshooting su database SQL e Couchbase.", "Perform data validation and troubleshooting using SQL and Couchbase databases."],
        ["Validazione di flussi a eventi e integrazioni di sistema con RabbitMQ.", "Validate event-driven workflows and system integrations leveraging RabbitMQ."],
        ["Valutazione e proposta di nuovi strumenti di test e miglioramenti di processo per rendere più efficace il QA.", "Evaluate and propose new testing tools and process improvements to enhance QA effectiveness."],
        ["Sviluppo e manutenzione di soluzioni di test automatico con Tosca, Robot Framework e Visual Studio.", "Develop and maintain automated test solutions using Tosca, Robot Framework and Visual Studio."]] },
    { company: "Paradox Engineering · Novazzano, Switzerland", title: "IoT Software QA Leader", period: ["Novembre 2018 – Settembre 2025", "November 2018 – September 2025"],
      tags: ["Automation","API","Agile","Team leading","IoT"],
      intro: ["Azienda che progetta soluzioni Internet of Things innovative per la gestione di dispositivi e dati in ambienti industriali e urbani intelligenti. Con la responsabilità di costruire, selezionare, avviare e guidare il team QA, portando avanti il rilascio dei prodotti in un framework Agile:",
              "A designer of innovative Internet of Things solutions to enhance device and data management in smart industrial and urban environments where with responsibility for building, recruiting, ramping up and providing leadership to the QA team, driving product delivery in an Agile framework, I successfully:"],
      points: [
        ["Analisi dei dati per il miglioramento continuo dello sviluppo di piattaforme IoT e NMS, con allineamento a standard di conformità e metriche di qualità.", "Curate data to examine and implement continuous improvement efforts across IoT and NMS platform development operations, driving an alignment to conformance standards and quality metrics."],
        ["Definizione con i Product Owner di metriche di copertura per individuare criticità su requisiti e qualità prima del rilascio.", "Partner with product owner teams to develop coverage metrics to identify and uncover requirements and quality concerns prior to software market release and deployment."],
        ["Collaborazione con il team di sviluppo sulle best practice, per consegnare funzionalità Smart City testate, robuste e affidabili.", "Collaborate with the development team to drive development best practice to deliver fully tested, robust and reliable Smart Cities features to end users."],
        ["Contributo al processo di sviluppo prodotto, con proposte per migliorare i tempi di rilascio.", "Provide input into the product development process, advising on changes to enhance release times."],
        ["Piani di test API e UI ed esecuzione dei test case per scoprire difetti e verificare l'allineamento delle roadmap ai requisiti di progetto.", "Iterate API and UI test plans and execute test cases to uncover defects and verify roadmaps are aligned with project requirements."],
        ["Valutazione e selezione delle piattaforme per test management end-to-end, automazione e simulazione.", "Evaluated and selected platforms for the end-to-end test management, automation, and simulation process."],
        ["Individuazione delle aree di miglioramento di QA e test engineer, con feedback, coaching e formazione.", "Identify QA and test engineer performance gaps and providing feedback coaching and training when required."],
        ["Collaborazione con i Product Owner nella direzione della test automation di diverse applicazioni su più ambienti.", "Partner with Product Owners to direct test automation of various applications in multiple environments."],
        ["Definizione di procedure di qualità e test di alto livello, con coaching ai team di sviluppo interni.", "Articulate best-in-class quality and test procedures, providing coaching to internal development teams."]] },
    { company: "Leonardo S.p.A · Milan, Italy", title: "Head of Communication Integration – PMR Division", period: ["Giugno 2016 – Settembre 2018", "June 2016 – September 2018"],
      tags: ["Project management","Telecommunications"],
      intro: ["Azienda presente in oltre 150 paesi, leader nei settori aerospazio, difesa e sicurezza, dove ho ricoperto ruoli di crescente responsabilità.", "With a presence in over 150 countries, a leader in the aerospace, defence and security sectors where across expanding roles of accountability, I seamlessly:"],
      points: [
        ["Project management delle attività di integrazione tra reti Access e Core, definendo scadenze dei deliverable e struttura dei progetti.", "Project managed integration efforts across Access and Core networks, establishing deliverables schedules and project frameworks."],
        ["Standardizzazione di strumenti e metodologie QA per snellire le attività del team e rendere coerenti test e validazione.", "Standardized QA tools and methodologies to streamline team activities and ensure a consistency in product testing and validation."],
        ["Progettazione e conduzione di workshop per condividere le best practice di integrazione e affrontare problemi tecnici e blocchi di progetto.", "Designed and led workshops to capture and share best-in-class integration practices and address technical challenges and project roadblocks."]] },
    { company: "Leonardo S.p.A · Milan, Italy", title: "Simulcast System Test Team Leader", period: ["Marzo 2008 – Giugno 2016", "March 2008 – June 2016"],
      tags: ["Team leading","Telecommunications"],
      intro: null,
      points: [
        ["Creazione del team di test, formazione dei nuovi assunti, guida e supporto tecnico continuo.", "Oversaw the creation of the Test team, directing new hire training and development and providing ongoing guidance and technical support."],
        ["Test del nuovo software con strumenti embedded per ottimizzare rilascio e funzionalità dei sistemi di rete radiomobile.", "Iterated and led testing of new software using a range of embedded tools to optimize the release and functionality of mobile radio network systems."],
        ["Strutturazione e guida del processo di verifica QA, valutando la conformità agli standard nella progettazione di reti radio mission critical.", "Structured and led the Quality Assurance verification process, assessing conformance to established standards across mission-critical radio network design activities."],
        ["Aggiornamento di processi, linee guida QA e documentazione per mantenere la conformità a certificazioni e specifiche cliente.", "Assessed and updated processes, QA guidelines and documentation to maintain compliance to certification guidelines and customer specifications."],
        ["Raccolta di feedback per orientare la pianificazione delle funzionalità e l'evoluzione del prodotto.", "Curated feedback to shape software features planning, and the product refinement and iteration process."],
        ["Indagine sui problemi di qualità segnalati, con Root Cause Analysis e registrazione dei risultati.", "Investigated reported quality issues, implementing Root Cause Analysis and recording findings."]] },
    { company: "Siemens / Nokia Siemens Networks · Milan, Italy", title: "GSM System Test Engineer", period: ["Ottobre 2004 – Marzo 2008", "October 2004 – March 2008"],
      tags: ["Telecommunications"],
      intro: ["Responsabile della progettazione dei piani di test e della validazione delle funzionalità dei prototipi Siemens GSM BSS:", "With broad responsibility for designing testing plans and validating Siemens GSM BSS prototype functionality, I:"],
      points: [
        ["Coach e mentor del team QA per accrescerne le capacità, con aggiornamenti regolari sui risultati dei test agli stakeholder interni ed esterni.", "Served as a coach and mentor to the QA team to increase capabilities while providing regular updates to internal and external stakeholder groups on test results."],
        ["Gestione del tracciamento difetti, analisi dei bug e supervisione della risoluzione dei guasti.", "Managed defect tracking, conducted bug investigations, and oversaw the fault resolution process."]] }
  ],
  education: [
    ["Executive MBA: Project Management, HR, Qualità e Strategia aziendale (2012) – Finmeccanica BEST Program, Milano", "Executive MBA: Project Management, HR, Quality & Business Strategy (2012) – Finmeccanica BEST Program, Milan, Italy"],
    ["Laurea magistrale in Ingegneria delle Telecomunicazioni (2003) – Università di Pisa", "Master of Science in Telecommunications Engineering (2003) – University of Pisa, Italy"],
    ["ISTQB Certified Tester, Foundation e Agile Extension – Alten Italia S.p.A. (2015)", "ISTQB Certified Tester – Foundation & Agile Extension – Alten Italia S.p.A. (2015)"]],
  tools: ["MS Office Suite","Python","Robot Framework","Selenium","Embedded Systems","Jenkins","JMeter","Postman","CI/CD Pipelines","Jira","MySQL","GSM","Linux","Unix","Photoshop","Pytest"],
  languages: ["Italiano (madrelingua) · Inglese (C1 – avanzato)", "Italian (Native fluency) · English (C1 – Advanced)"],
  tagsInItalian: { "Automation": "Automazione", "Telecommunications": "Telecomunicazioni" }
};
