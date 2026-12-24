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

--- Carte de saisie : cliquer pour repositionner le point
SELECT 'html' AS component,
    '<div class="form-label">Repositionner l''aire sur la carte</div>'
    || '<div id="map" style="height:420px;border-radius:8px;border:1px solid #dce1e7;margin-bottom:.5rem" '
    || 'data-lat="' || coalesce((SELECT covoit_Lat FROM aires WHERE id = CAST($id AS INTEGER)), 44.52) || '" '
    || 'data-lon="' || coalesce((SELECT covoit_Lon FROM aires WHERE id = CAST($id AS INTEGER)), 3.50) || '" '
    || 'data-zoom="14" data-points="/aires/points_json.sql" data-id="' || CAST($id AS INTEGER) || '"></div>'
    || '<small class="text-secondary">Cliquez sur la carte pour repositionner le point (marqueur déplaçable).</small>' AS html;

--- Modifier l'aire
SELECT
    'form' as component,
    'edit' as id,
    '' as validate;
    
     SELECT 'Aire de covoiturage' AS label, 'covoit' AS name, 'replace-user' as prefix_icon, (SELECT covoit FROM aires WHERE id=$id) as value, TRUE as required;
     SELECT 'Latitude' AS label, 'Lat' AS name, 'world-latitude' as prefix_icon, 4 as width, (SELECT covoit_Lat FROM aires WHERE id=$id) as value, TRUE as required;
     SELECT 'Longitude' AS label, 'Lon' AS name, 'world-longitude' as prefix_icon, 4 as width, (SELECT covoit_Lon FROM aires WHERE id=$id) as value, TRUE as required;

select 
    'button' as component;
select 
    '/aires/aire_update.sql?id='||$id as link,
    'edit'         as form,
    'teal'      as color,
    'Modifier'         as title;
select 
    '/aires.sql' as link,
    'edit'            as form,
    'secondary'          as outline,
    'Annuler'         as title;
