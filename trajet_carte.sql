SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'redirect' AS component, '/index.sql?tab=2' AS link WHERE NOT EXISTS (SELECT 1 FROM trajets WHERE id = $id);

SELECT 'button' AS component, 'sm' AS size, 'pill' AS shape;
SELECT 'Retour à mes trajets' AS title, '/index.sql?tab=3' AS link, 'arrow-back-up' AS icon, 'teal' AS outline;

SELECT 'text' AS component,
    -- Ligne 1 : destination (en gras) et date ; Ligne 2 : départ et distance
    '**' || replace(arrivee, '[', '&#91;') || '**'
      || ' — le ' || strftime('%d/%m/%Y', jour) || ' à ' || strftime('%Hh%M', heure)
    || CHAR(10) || CHAR(10)
    || 'Départ : ' || replace(depart, '[', '&#91;')
      || CASE WHEN distance_km IS NOT NULL THEN ' — Distance : ' || distance_km || ' km' ELSE '' END
    AS contents_md
    FROM trajets WHERE id = $id;

SELECT 'dynamic' AS component, sqlpage.run_sql('_carte_trajet.sql', json_object('id', $id)) AS properties;
