SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

-- Bilan réservé à la collectivité (groupe 3) et à l'administration (groupe 4) : les membres sont redirigés
SELECT 'redirect' AS component, '/index.sql' AS link
WHERE CAST($group_id AS INTEGER) < 3;

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'text' AS component, '# Bilan covoiturage' AS contents_md;

-- Totaux cumulés
SELECT 'datagrid' AS component;
SELECT 'CO2 épargné' AS title, ROUND((SELECT COALESCE(SUM(co2_kg), 0) FROM bilan_mensuel), 1) || ' kg' AS description, 'leaf' AS icon, 'teal' AS color;
SELECT 'Km parcourus en covoiturage' AS title, ROUND((SELECT COALESCE(SUM(km_passager), 0) FROM bilan_mensuel), 1) || ' km' AS description, 'map-route' AS icon, 'teal' AS color;
SELECT 'Km proposés comme conducteur' AS title, ROUND((SELECT COALESCE(SUM(km_conducteur), 0) FROM bilan_mensuel), 1) || ' km' AS description, 'steering-wheel' AS icon, 'teal' AS color;

-- Détail par mois (tous)
SELECT 'text' AS component, '#### Détail par mois' AS contents_md;
SELECT 'table' AS component, 'pas de données pour le moment' AS empty_description;
SELECT substr(mois, 6, 2) || '/' || substr(mois, 1, 4) AS Mois,
       ROUND(SUM(km_conducteur), 1) || ' km' AS "Km conducteur",
       ROUND(SUM(km_passager), 1) || ' km' AS "Km passager",
       ROUND(SUM(co2_kg), 1) || ' kg' AS "CO2 épargné"
FROM bilan_mensuel GROUP BY mois ORDER BY mois DESC;

-- Suivi et traitement mensuel : réservé à la collectivité et à l'administration
SELECT 'text' AS component, '#### Suivi et traitement mensuel' AS contents_md WHERE CAST($group_id AS INTEGER) >= 3;
SELECT 'table' AS component, 'Traitement' AS markdown, 'pas de données pour le moment' AS empty_description WHERE CAST($group_id AS INTEGER) >= 3;
SELECT substr(b.mois, 6, 2) || '/' || substr(b.mois, 1, 4) AS Mois,
       ROUND(SUM(b.km_conducteur) + SUM(b.km_passager), 1) || ' km' AS "Total km",
       ROUND(SUM(b.co2_kg), 1) || ' kg' AS "CO2",
       CASE WHEN m.traite = 1
            THEN '![](/icons/square-check.svg) Traité le ' || strftime('%d/%m/%Y', m.traite_le) || coalesce(' (' || m.traite_par || ')', '') || ' — [annuler](/bilan_traiter.sql?mois=' || b.mois || ')'
            ELSE '[![](/icons/square.svg) Marquer comme traité](/bilan_traiter.sql?mois=' || b.mois || ')' END AS "Traitement"
FROM bilan_mensuel b LEFT JOIN bilan_mois m ON m.mois = b.mois
WHERE CAST($group_id AS INTEGER) >= 3
GROUP BY b.mois ORDER BY b.mois DESC;

-- Détail par utilisateur : réservé à la collectivité et à l'administration
SELECT 'text' AS component, '#### Détail par utilisateur' AS contents_md WHERE CAST($group_id AS INTEGER) >= 3;
SELECT 'table' AS component, TRUE AS sort, TRUE AS search, 'pas de données pour le moment' AS empty_description WHERE CAST($group_id AS INTEGER) >= 3;
SELECT user_id AS Utilisateur,
       substr(mois, 6, 2) || '/' || substr(mois, 1, 4) AS Mois,
       ROUND(km_conducteur, 1) AS "Km conducteur",
       ROUND(km_passager, 1) AS "Km passager",
       ROUND(co2_kg, 1) AS "CO2 (kg)"
FROM bilan_mensuel WHERE CAST($group_id AS INTEGER) >= 3 ORDER BY mois DESC, user_id;
