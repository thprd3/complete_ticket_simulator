-- Eksempeldata. Kjøres med:  flask --app app init-db --seed

INSERT INTO topics (id, name) VALUES
    (1, 'Nettverk'),
    (2, 'Brukere og rettigheter'),
    (3, 'Tjenester og prosesser');

INSERT INTO tickets (topic_id, title, description, difficulty, script_name) VALUES
    (1, 'Ingen nettilgang',
     'En bruker melder at PC-en ikke kommer på nett. Andre maskiner på samme nettverk fungerer fint. Finn ut hva som er galt og rett feilen.',
     1, 'nett_adapter_deaktivert.ps1'),
    (1, 'Nettsider laster ikke, men ping til IP fungerer',
     'Brukeren kan pinge 8.8.8.8, men ingen nettsider åpnes i nettleseren. Finn årsaken og rett feilen.',
     2, 'dns_feil_server.ps1'),
    (2, 'Får ikke åpnet felles mappe',
     'En bruker får "Ingen tilgang" når hun prøver å åpne mappen C:\\Felles. Det fungerte i går.',
     2, 'felles_mappe_ingen_tilgang.ps1'),
    (3, 'Utskrift henger',
     'Ingenting skjer når brukerne skriver ut. Utskriftskøen ser ut til å ha stoppet helt.',
     1, 'utskrift_spooler_deaktivert.ps1');
