// All the texts of the home page. Each pair is [Italian, English]; a single text is the same in both.
const CV = {
  ui: {
    lead: ["Passione e tenacia, un test alla volta", "Passion and persistence, one test at a time"],
    download: ["Scarica il CV (PDF, in inglese)", "Download CV (PDF)"],
    path: ["Il mio percorso", "My path"],
    skills: ["Competenze", "Skills"],
    education: ["Formazione", "Education"],
    photography: ["Fotografia", "Photography"],
    demoWhat: ["Qui provo, in piccolo, quello che sto approfondendo oggi. Ho preparato un'applicazione finta per gestire una carta di pagamento e la uso come banco di prova.",
               "This is where I try, on a small scale, what I am exploring today. I prepared a make-believe application to manage a payment card, and I use it as a test bench."],
    demoHow: ["Si parte dai requisiti. Un assistente AI propone la strategia e i casi di test, io li rivedo e li approvo, e solo allora diventano test automatici. Puoi usare l'applicazione, inserire dei difetti e lanciare i test per vedere se li trovano.",
              "It starts from the requirements. An AI assistant proposes the strategy and the test cases, I review and approve them, and only then do they become automated tests. You can use the application, insert some defects and run the tests to see if they find them."],
    demoLimits: ["L'automazione è solo una parte del mio lavoro. Il resto, soprattutto le persone, in una demo non ci sta.",
                 "Automation is only one part of my work. The rest, above all the people, does not fit in a demo."],
    demoOpen: ["Prova la demo", "Try the demo"],
    demoRuns: ["Lancia i test", "Run the tests"],
    demoCode: ["Codice su GitHub", "Code on GitHub"],
    photoText: ["Per anni ho fotografato persone, concerti e matrimoni. Sembra lontano dal testing, ma chiede cose simili: pazienza, attenzione ai dettagli e la capacità di mettere le persone a proprio agio.",
                "For years I photographed people, concerts and weddings. It seems far from testing, but it asks for similar things: patience, attention to detail and the ability to put people at ease."],
    photoOpen: ["Guarda le foto", "See the photos"]
  },
  path: [
    { years: ["2025 – oggi", "2025 – today"], companies: [["Fincons", "https://www.finconsgroup.com"]], image: "payments",
      role: "Digital Payments QA Lead · Lugano",
      text: ["Sono tornato alla consulenza, in un settore per me nuovo: i pagamenti digitali. Affianco le persone dedicate al test ed esploro la generazione automatica di documentazione e test.",
             "I went back to consulting, in a field that is new to me: digital payments. I support the people who work on testing, and I explore how documentation and tests can be generated automatically."],
      link: { href: "#demo", text: ["Ne trovi un piccolo esempio qui sotto.", "There is a small example below."] } },
    { years: "2018 – 2025", companies: [["Paradox Engineering", "https://www.pdxeng.ch"]], image: "smart-city",
      role: "IoT Software QA Leader · Novazzano",
      text: ["IoT e smart city. Ho assunto e formato il team interno, coordinato consulenti di tre aziende, realizzato i laboratori, scelto gli strumenti e definito i processi di test. Con i DevOps abbiamo costruito le pipeline e l'automazione, su due framework. Qui ho approfondito Agile, e ho visto che le capacità umane contano quanto quelle tecniche.",
             "IoT and smart cities. I hired and trained the internal team, coordinated consultants from three companies, set up the labs, chose the tools and defined the test processes. Together with DevOps we built the pipelines and the automation, on two frameworks. Here I went deeper into Agile, and saw that human skills matter as much as technical ones."] },
    { years: "2008 – 2018", companies: [["Leonardo", "https://www.leonardo.com"]], image: "radio",
      role: ["Test Team Leader, poi Head of Communication Integration · Milano", "Test Team Leader, then Head of Communication Integration · Milan"],
      text: ["Dieci anni, un grande pezzo della mia vita. Ho fondato un team: ho assunto e formato le persone e realizzato i laboratori, dagli acquisti ai cablaggi, fino alla modifica dei locali. Poi ho guidato un'organizzazione con più team. Con il customer service sono andato all'estero per collaudi e situazioni critiche, e ho dato supporto durante eventi in cui le comunicazioni non potevano fermarsi. Ho lavorato ai test di interoperabilità DMR, perché apparati di costruttori diversi si parlassero. Nel frattempo ho conseguito l'Executive MBA BEST, con menzione speciale.",
             "Ten years, a big part of my life. I started a team: I hired and trained people and set up the labs, from purchasing to cabling, even altering the rooms. Later I led an organisation with several teams. With customer service I travelled abroad for acceptance tests and critical situations, and I gave support during events where communications could not stop. I worked on DMR interoperability tests, so that equipment from different manufacturers could talk to each other. Along the way I completed the BEST Executive MBA, with a special mention."] },
    { years: "2004 – 2008", companies: [["Siemens", "https://www.siemens.com"], ["Nokia Siemens Networks", "https://www.nokia.com"]], image: "mobile-networks",
      role: ["GSM System Test Engineer · Milano", "GSM System Test Engineer · Milan"],
      text: ["Dopo la laurea in Ingegneria delle Telecomunicazioni e una tesi sulle reti mobili, era il lavoro perfetto. Integravo reti di accesso 2G e 3G, telefoni e core network, tra hardware, firmware e software. In una realtà molto organizzata ho imparato come nasce un prodotto e, soprattutto, come si testa. Ho lavorato a fondo sugli standard, seguito i collaudi con i clienti e iniziato a formare altre persone.",
             "After a degree in Telecommunications Engineering and a thesis on mobile networks, it was the perfect job. I integrated 2G and 3G access networks, phones and the core network, across hardware, firmware and software. In a very organised environment I learned how a product is made and, above all, how it is tested. I worked in depth on the standards, took part in acceptance tests with customers and started training other people."] }
  ],
  skills: [
    { title: ["Persone e team", "People and teams"],
      items: [["Guida dei team", "Team leadership"], ["Selezione e formazione", "Hiring and training"], "Coaching", ["Rapporto con clienti e fornitori", "Customers and vendors"]] },
    { title: ["Qualità e metodo", "Quality and method"],
      items: [["Strategia e piani di test", "Test strategy and plans"], ["Analisi dei requisiti", "Requirements analysis"], ["Analisi dei difetti", "Defect analysis"], ["Collaudi e UAT", "Acceptance and UAT"], ["Processi QA", "QA processes"]] },
    { title: ["Progetti", "Projects"],
      items: ["Project management", "Agile", "Scrum", "Kanban", ["Pianificazione dei rilasci", "Release planning"]] },
    { title: ["Tecnica e strumenti", "Technology and tools"],
      items: ["Robot Framework", "Tosca", "Python", "Postman", "SQL", "Jenkins", "CI/CD", "Jira", "Linux", "API", "IoT", "GSM / DMR"] },
    { title: ["Intelligenza artificiale", "Artificial intelligence"],
      items: [["Studio delle architetture di AI agentica", "Studying agentic AI architectures"], ["Configurazione di agenti e skill", "Configuring agents and skills"], ["Test e documentazione assistiti dall'AI", "AI-assisted tests and documentation"]] }
  ],
  education: [
    "Executive MBA, Finmeccanica BEST Program (2012)",
    ["Laurea magistrale in Ingegneria delle Telecomunicazioni, Università di Pisa (2003)", "MSc in Telecommunications Engineering, University of Pisa (2003)"],
    "ISTQB Certified Tester, Foundation & Agile Extension (2015)"
  ],
  photos: ["rock", "melani", "like-in-a-tale"]   // folders of the gallery
};
