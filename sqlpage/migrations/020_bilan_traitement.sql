-- Statut de traitement d'un mois (ex. subvention versée), pour un futur traitement de ces données.
CREATE TABLE bilan_mois (
    mois       TEXT PRIMARY KEY,   -- 'AAAA-MM'
    traite     INTEGER NOT NULL DEFAULT 0,
    traite_le  TIMESTAMP,
    traite_par TEXT
);
