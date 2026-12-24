-- Page aussi accessible directement : le groupe est relu dans la session, jamais dans l'URL
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

SELECT 
    'button' AS component,
    'sm'     AS size,
    'pill'   AS shape WHERE $group_id>0;
SELECT 
    'Je propose un trajet' AS title,
    'trajet.sql' AS link,
    'circle-plus' AS icon,
    'teal' AS outline WHERE $group_id>0;
SELECT 
    'Préférences' AS title,
    'map-star' AS icon,
    '/comptes/user.sql?tab=Mes préférences' AS link,
    'teal' AS color WHERE $group_id>0;
SELECT 
    'help' AS icon,
    '#help1' AS link,
    'teal' AS color
WHERE $group_id>0;

SELECT 
    'toast' AS component,
    'help1' AS id,
    'help1' AS trigger,
    'Aide' AS title,
    'Tu peux utiliser la barre de recherche pour trouver une destination. Clique sur un trajet pour réserver. Les trajets complets sont en rouge.' AS description_md,
    'help' AS icon,
    'teal' AS color,
    0 AS duration,
    TRUE AS dismissible
WHERE $group_id>0;

-- Mois affiché : paramètre d'URL, sinon mois du premier trajet trouvé par la recherche, sinon mois courant
SET mois = coalesce(
    (SELECT $month WHERE date($month || '-01') IS NOT NULL AND length($month) = 7),
    (SELECT strftime('%Y-%m', min(jour)) FROM trajets
     WHERE date(jour) >= date('now') AND $recherche <> ''
       AND (lower(arrivee) LIKE '%' || lower($recherche) || '%' OR ($group_id > 0 AND lower(depart) LIKE '%' || lower($recherche) || '%'))),
    strftime('%Y-%m', 'now')
);

SELECT
    'calendar' AS component,
    'calendrier-trajets' AS id,
    $mois AS month,
    2 AS tab,
    1 AS week_numbers,
    'Filtrer par destination' AS search_placeholder,
    coalesce($recherche, '') AS search_value,
    'Aucun trajet à venir pour ce mois.' AS empty;

-- Trajets à venir, un par ligne (y compris les jours voisins visibles dans la grille).
-- Le lieu de départ peut être une adresse personnelle : il n'est montré qu'aux personnes connectées.
SELECT
    date(t.jour) AS date,
    strftime('%Hh%M', t.heure) AS time,
    trim(t.arrivee) AS title,
    CASE WHEN $group_id > 0 THEN trim(t.depart) END AS depart,
    CASE WHEN t.places - coalesce(t.reserves, 0) <= 0 THEN 'complet'
         WHEN t.places - coalesce(t.reserves, 0) = 1 THEN '1 place'
         ELSE (t.places - coalesce(t.reserves, 0)) || ' places' END AS detail,
    'Départ ' || CASE WHEN $group_id > 0 THEN trim(t.depart) || ', ' ELSE '' END || 'arrivée ' || trim(t.arrivee) || ' à ' || strftime('%Hh%M', t.heure) || CASE WHEN $group_id > 0 AND t.places > coalesce(t.reserves, 0) THEN ' — cliquer pour réserver' ELSE '' END AS description,
    CASE WHEN t.places - coalesce(t.reserves, 0) <= 0 THEN 'red' ELSE 'teal' END AS color,
    CASE WHEN $group_id > 0 AND t.places > coalesce(t.reserves, 0) THEN '/resa.sql?id=' || t.id END AS link
FROM trajets t
WHERE date(t.jour) >= date('now')
  AND date(t.jour) BETWEEN date($mois || '-01', '-6 days') AND date($mois || '-01', '+1 month', '+6 days')
  AND (coalesce($recherche, '') = ''
       OR lower(t.arrivee) LIKE '%' || lower($recherche) || '%'
       OR ($group_id > 0 AND lower(t.depart) LIKE '%' || lower($recherche) || '%'))
ORDER BY date(t.jour), t.heure;
