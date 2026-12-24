SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Seul le conducteur peut changer l'heure, et seulement sans réservation
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE sqlpage.request_method() <> 'POST'
   OR strftime('%H:%M', :heure) IS NULL
   OR NOT EXISTS (SELECT 1 FROM trajets WHERE id = :trajet_id AND user_id = $utilisateur AND coalesce(reserves, 0) = 0);

UPDATE trajets SET heure = :heure WHERE id = :trajet_id AND user_id = $utilisateur;

-- Variables nécessaires aux alertes
SET dep_date = (SELECT jour FROM trajets WHERE id = :trajet_id);
SET user_search_A = (SELECT arrivee FROM trajets WHERE id = :trajet_id);
SET arr_Lon = (SELECT arr_Lon FROM trajets WHERE id = :trajet_id);
SET arr_Lat = (SELECT arr_Lat FROM trajets WHERE id = :trajet_id);

SET mail_results = sqlpage.run_sql('envoi_alerte.sql');

SELECT 'redirect' AS component, '/index.sql?tab=3&stab=1' AS link;
