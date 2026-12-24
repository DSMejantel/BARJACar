-- Page aussi accessible directement : le groupe est relu dans la session, jamais dans l'URL
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

-- Les calculs de distance/CO2 et la comptabilisation mensuelle sont faits par index.sql à chaque chargement.

SELECT 
    'columns' AS component;

SELECT 
    'Impact Environnemental' AS title,
    ROUND((SELECT COALESCE(SUM(co2_kg), 0) FROM bilan_mensuel), 1) || ' kg' AS value,
    'de CO2 épargné' AS small_text,
    'leaf' AS icon,
    'teal' AS icon_color,
    'orange' AS value_color,
    'Cumul depuis le lancement, par l''ensemble des usagers' AS description,
    json_object('icon', 'map-route', 'color', 'teal',
        'description', ROUND((SELECT COALESCE(SUM(km_passager), 0) FROM bilan_mensuel), 1) || ' km parcourus en covoiturage') AS item,
    json_object('icon', 'steering-wheel', 'color', 'teal',
        'description', ROUND((SELECT COALESCE(SUM(km_conducteur), 0) FROM bilan_mensuel), 1) || ' km proposés comme conducteur') AS item,
    4 AS size;