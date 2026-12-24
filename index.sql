-- Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, 
       sqlpage.run_sql('shell.sql', json_object('group_id', $group_id)) AS properties;

-- Message si droits insuffisants sur une page
SELECT 'alert' as component,
    'Attention !' as title,
    'Vous ne possédez pas les droits suffisants pour accéder à cette page.' 
    as description_md,
    'alert-circle' as icon,
    'red' as color
WHERE $restriction IS NOT NULL;

SELECT 'alert' as component,
    'Attention !' as title,
    'Le code est invalide. Il faut reprendre la prodédure d''inscription'  as description_md,
    'alert-circle' as icon,
    'red' as color
WHERE $code_incorrect IS NOT NULL;

-- 1) Distance (repli Haversine) et CO2 des trajets passés, avant comptabilisation
UPDATE trajets SET distance_km = ROUND((6371 * ACOS(
        COS(dep_Lat * 0.0174532925) * COS(arr_Lat * 0.0174532925) *
        COS((arr_Lon * 0.0174532925) - (dep_Lon * 0.0174532925)) +
        SIN(dep_Lat * 0.0174532925) * SIN(arr_Lat * 0.0174532925)) * 1.25), 1)
WHERE distance_km IS NULL AND date(jour) <= date('now') AND dep_Lat IS NOT NULL AND arr_Lat IS NOT NULL;

UPDATE trajets SET co2_kg = ROUND(distance_km
        * (SELECT COALESCE(SUM(r.places), 0) FROM resa r WHERE r.trajet_id = trajets.id AND r.validation = 1)
        * 0.104, 1)
WHERE co2_kg IS NULL AND distance_km IS NOT NULL AND date(jour) <= date('now');

-- 2) Bilan mensuel : comptabilisé une seule fois, puis conservé avec le compte
INSERT INTO bilan_mensuel (user_id, mois, km_conducteur, co2_kg)
SELECT t.user_id, strftime('%Y-%m', t.jour), COALESCE(SUM(t.distance_km), 0), COALESCE(SUM(t.co2_kg), 0)
FROM trajets t
WHERE t.comptabilise = 0 AND t.user_id IS NOT NULL AND date(t.jour) <= date('now') AND t.distance_km IS NOT NULL
  AND EXISTS (SELECT 1 FROM resa r WHERE r.trajet_id = t.id AND r.validation = 1)
GROUP BY t.user_id, strftime('%Y-%m', t.jour)
ON CONFLICT(user_id, mois) DO UPDATE SET km_conducteur = km_conducteur + excluded.km_conducteur, co2_kg = co2_kg + excluded.co2_kg;

INSERT INTO bilan_mensuel (user_id, mois, km_passager)
SELECT r.user_id, strftime('%Y-%m', t.jour), COALESCE(SUM(t.distance_km), 0)
FROM resa r JOIN trajets t ON t.id = r.trajet_id
WHERE t.comptabilise = 0 AND r.user_id IS NOT NULL AND r.validation = 1 AND date(t.jour) <= date('now') AND t.distance_km IS NOT NULL
GROUP BY r.user_id, strftime('%Y-%m', t.jour)
ON CONFLICT(user_id, mois) DO UPDATE SET km_passager = km_passager + excluded.km_passager;

UPDATE trajets SET comptabilise = 1 WHERE comptabilise = 0 AND date(jour) <= date('now') AND distance_km IS NOT NULL;

-- 3) Effacement des données personnelles des trajets de plus de 30 jours (statistiques déjà dans le bilan)
DELETE FROM resa WHERE trajet_id IN (SELECT id FROM trajets WHERE date(jour) <= date('now', '-30 days'));
DELETE FROM arrets WHERE trajet_id IN (SELECT id FROM trajets WHERE date(jour) <= date('now', '-30 days'));
DELETE FROM trajets WHERE date(jour) <= date('now', '-30 days');

-- 4) Aires privées (points de départ personnels) devenues orphelines
DELETE FROM aires WHERE coalesce(prive, 0) = 1 AND id NOT IN (SELECT aire_id FROM arrets WHERE aire_id IS NOT NULL);

-- 5) Notifications, sessions, codes et demandes périmés
DELETE FROM notifications WHERE created_at < datetime('now', '-30 days');
DELETE FROM login_session WHERE created_at < datetime('now', '-90 days');
DELETE FROM codes_verification WHERE created_at < datetime('now', '-1 day');
DELETE FROM besoins WHERE jour < date('now', '-1 days');

-- Message : retour réservation
SELECT 'alert' as component,
    'Merci !' as title,
    'La demande a bien été prise en compte. Le conducteur a été averti par courriel.' 
    as description_md,
    TRUE as dismissible,
    'car' as icon,
    'green' as color
WHERE $booking=1;

SELECT 'alert' as component,
    'Attention !' as title,
    'Cette demande ne peut pas être prise en compte (places insuffisantes, trajet passé, ou trajet que vous proposez vous-même).' 
    as description_md,
    TRUE as dismissible,
    'car' as icon,
    'red' as color
WHERE $booking=0;

----------------------------------------------
--- Bannière d'accueil (Non-connectés) ---
----------------------------------------------
SELECT 'hero' AS component,
    'BARJACar' AS title,
    'Le covoiturage solidaire et gratuit à Barjac.    
    Proposez vos trajets ou trouvez un conducteur en quelques clics.' AS description_md
WHERE $group_id = 0 AND $tab is Null;

------------------------------------------------------
--- Accès rapide Connexion / Inscription  ---
------------------------------------------------------
SELECT 
    'Créer un compte' AS title,
    'Inscrivez-vous en 1 minute pour proposer ou réserver des trajets.' AS description,
    'user-plus' AS icon,
    'teal' AS color,
    '/comptes/create.sql' AS link,
    'S''inscrire' AS button
WHERE $group_id = 0 AND $tab is Null;

SELECT 
    'Déjà inscrit ?' AS title,
    'Accédez à votre espace pour gérer vos réservations et vos alertes.' AS description,
    'lock' AS icon,
    'orange' AS color,
    '/comptes/signin.sql' AS link,
    'Se connecter' AS button
WHERE $group_id = 0 AND $tab is Null;

SELECT 
    'Comment ça marche ?' AS title,
    'Découvrez le fonctionnement du covoiturage solidaire à Barjac.' AS description,
    'help' AS icon,
    'orange' AS color,
    '/aide.sql' AS link,
    'En savoir plus' AS button
WHERE $group_id = 0 AND $tab is Null;

SELECT 
    'Installer l''application' AS title,
    'Accédez à BARJACar en un clic depuis votre écran d''accueil Android ou iPhone.' AS description,
    'device-mobile-down' AS icon,
    'teal' AS color,
    '/application.sql' AS link,
    'Mode d''emploi' AS button
WHERE $group_id = 0 AND $tab is Null;

-- Dashboard
SET is_subscribed = coalesce((
    SELECT COUNT(*) 
    FROM user_push_subscriptions 
    WHERE user_id = (
        SELECT username 
        FROM login_session 
        WHERE id = sqlpage.cookie('session')
    )
), 0);

SELECT 'button' AS component 
WHERE $group_id > 0 AND $is_subscribed = 0;

SELECT 'Activer les notifications' AS title,
       '#' AS link,
       'btn-pwa-push' AS id,
       'bell' AS icon,
       'orange' AS color
WHERE $group_id > 0 AND $is_subscribed = 0;

SET unread_notifs = coalesce((
    SELECT COUNT(*) 
    FROM notifications 
    WHERE user_id = (
        SELECT username 
        FROM login_session 
        WHERE id = sqlpage.cookie('session')
    ) AND coalesce(is_read, 0) = 0
), 0);

-- Onglets
SET tab = coalesce($tab, 1);
SELECT 'tab' AS component, TRUE AS center;
SELECT '' AS title, 'leaf' AS icon, 'index.sql?tab=7' AS link, CASE WHEN $tab='7' THEN 'teal' ELSE 'secondary' END AS color;
SELECT 'Mes trajets' AS title, 'car' AS icon, 'index.sql?tab=3' AS link, CASE WHEN $tab='3' THEN 'teal' ELSE 'secondary' END AS color WHERE $group_id>0;
SELECT 'Calendrier' AS title, 'calendar' AS icon, 'index.sql?tab=2' AS link, CASE WHEN $tab='2' THEN 'teal' ELSE 'secondary' END AS color;
SELECT 'Carte' AS title, 'map-search' AS icon, 'index.sql?tab=1' AS link, CASE WHEN $tab='1' THEN 'teal' ELSE 'secondary' END AS color;
SELECT 'Besoins' AS title, 'world-question' AS icon, 'index.sql?tab=4' AS link, CASE WHEN $tab='4' THEN 'teal' ELSE 'secondary' END AS color WHERE $group_id>0;
SELECT 'Aires' AS title, 'bus-stop' AS icon, 'index.sql?tab=5' AS link, CASE WHEN $tab='5' THEN 'teal' ELSE 'secondary' END AS color;
SELECT 
    CASE WHEN $unread_notifs > 0 THEN 'Notifs (' || $unread_notifs || ')' ELSE 'Notifs' END AS title, 
    CASE WHEN $unread_notifs > 0 THEN 'bell-ringing' ELSE 'bell' END AS icon, 
    'index.sql?tab=6' AS link, 
    CASE WHEN $tab='6' THEN 'teal' ELSE 'secondary' END AS color 
WHERE $group_id > 0;

-- Chargement dynamique de l'onglet actif
SELECT 'dynamic' AS component, 
sqlpage.run_sql(
    CASE $tab
        WHEN '1' THEN 'index_onglet_1.sql'
        WHEN '2' THEN 'index_onglet_2.sql'
        WHEN '3' THEN 'index_onglet_3.sql'
        WHEN '4' THEN 'index_onglet_4.sql'
        WHEN '5' THEN 'index_onglet_5.sql'
        WHEN '6' THEN 'index_onglet_6.sql'
        WHEN '7' THEN 'index_onglet_7.sql'
        ELSE 'index_onglet_1.sql'
    END,
    json_object('group_id', $group_id, 'tab', $tab, 'stab', $stab, 'month', $month, 'validation', $validation, 'recherche', $recherche, 'notif_id', $notif_id)) AS properties;
