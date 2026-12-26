-- Comptabilisation du bilan PAR RÉSERVATION VALIDÉE (et non plus à la date du trajet).
-- Avant, un trajet était figé « comptabilisé » dès sa date passée, même sans réservation
-- validée : une validation arrivant après restait alors à 0 kg. On suit désormais chaque
-- réservation individuellement.
ALTER TABLE resa ADD COLUMN comptabilise INTEGER DEFAULT 0;

-- Les réservations rattachées à un trajet déjà comptabilisé sont considérées comme déjà
-- prises en compte : on ne les recompte pas (évite tout double comptage lors de la mise
-- à jour, le bilan historique restant inchangé).
UPDATE resa SET comptabilise = 1
WHERE trajet_id IN (SELECT id FROM trajets WHERE comptabilise = 1);
