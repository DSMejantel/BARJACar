-- Liste JSON des aires de covoiturage publiques existantes.
-- Sert de contexte (marqueurs gris) sur la carte de saisie.
-- Réservé aux utilisateurs connectés ; exclut les points privés et l'aire en cours d'édition ($id).
SELECT 'json' AS component, 'array' AS type;

SELECT id,
       covoit AS nom,
       covoit_Lat AS lat,
       covoit_Lon AS lng
FROM aires
WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 1
  AND covoit_Lat IS NOT NULL
  AND covoit_Lon IS NOT NULL
  AND (coalesce($id, '') = '' OR id <> CAST($id AS INTEGER))
  AND EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));
