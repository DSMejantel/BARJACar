-- Aires privées : points de départ qu'un conducteur propose comme lieu de rencontre.
-- Invisibles des listes publiques et de l'administration ; visibles seulement
-- comme point de rencontre du trajet auquel elles sont rattachées.
ALTER TABLE aires ADD COLUMN prive INTEGER DEFAULT 0;
