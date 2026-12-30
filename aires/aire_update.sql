SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 3;

-- Mettre à jour l'aire (nom + position) ; valider la demande si demandé (valider=1)
UPDATE aires
SET covoit = :covoit,
    covoit_Lat = :Lat,
    covoit_Lon = :Lon,
    valide = CASE WHEN coalesce($valider, '') = '1' THEN 1 ELSE coalesce(valide, 1) END
WHERE id = $id
RETURNING
   'redirect' AS component,
   '/aires.sql?tab=' || CASE WHEN coalesce(valide, 1) = 1 THEN 'Aires' ELSE 'Demandes' END as link;
