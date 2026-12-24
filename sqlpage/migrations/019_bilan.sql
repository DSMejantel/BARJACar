-- Bilan mensuel des kilomètres covoiturés, conservé avec le compte (pour une éventuelle subvention).
-- Alimenté quand un trajet est passé, puis conservé même après l'effacement du trajet.
CREATE TABLE bilan_mensuel (
    user_id       TEXT NOT NULL,
    mois          TEXT NOT NULL,            -- 'AAAA-MM'
    km_conducteur REAL NOT NULL DEFAULT 0,  -- km de trajets conduits ayant eu au moins un passager validé
    km_passager   REAL NOT NULL DEFAULT 0,  -- km parcourus comme passager validé
    co2_kg        REAL NOT NULL DEFAULT 0,  -- CO2 épargné attribué au conducteur
    PRIMARY KEY (user_id, mois)
);

-- Marqueur : le trajet a déjà été comptabilisé dans le bilan (évite tout double comptage)
ALTER TABLE trajets ADD COLUMN comptabilise INTEGER DEFAULT 0;
