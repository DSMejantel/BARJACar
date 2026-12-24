SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 3;

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Retour à la liste
SELECT 'button' AS component;
SELECT 'Retour à la liste des aires' AS title, '/aires.sql' AS link, 'arrow-left' AS icon, 'teal' AS outline;

--- Carte de saisie : cliquer pour positionner le point
SELECT 'html' AS component,
    '<div class="form-label">Positionner l''aire sur la carte</div>'
    || '<div id="map" style="height:420px;border-radius:8px;border:1px solid #dce1e7;margin-bottom:.5rem" '
    || 'data-lat="44.52" data-lon="3.50" data-zoom="11" data-points="/aires/points_json.sql" data-id=""></div>'
    || '<small class="text-secondary">Cliquez sur la carte pour placer le point (marqueur déplaçable). Les coordonnées se remplissent automatiquement ; vous pouvez aussi les saisir à la main.</small>' AS html;

--- Formulaire : poste vers aires.sql qui réalise l'INSERT
SELECT
    'form' as component,
    '/aires.sql' AS action,
    'Valider' as validate;

     SELECT 'Aire de covoiturage' AS label, 'covoit' AS name, 'bus-stop' as prefix_icon, TRUE as required;
     SELECT 'Latitude' AS label, 'Lat' AS name, 'world-latitude' as prefix_icon, 4 as width, TRUE as required;
     SELECT 'Longitude' AS label, 'Lon' AS name, 'world-longitude' as prefix_icon, 4 as width, TRUE as required;
