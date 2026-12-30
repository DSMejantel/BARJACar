SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component,
        'index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 3;

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

--Insertion dans la base
 INSERT INTO aires(covoit, covoit_Lon, covoit_Lat) 
    SELECT :covoit, :Lon, :Lat WHERE :covoit IS NOT NULL;
    

-- Onglets : Aires (validées) / Demandes (en attente)
SELECT 'tab' AS component, TRUE AS center;
SELECT 'Aires' AS title, 'aires.sql?tab=Aires' AS link, CASE WHEN coalesce($tab, 'Aires') = 'Aires' THEN TRUE ELSE FALSE END AS active;
SELECT 'Demandes (' || (SELECT count(*) FROM aires WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 0) || ')' AS title,
       'aires.sql?tab=Demandes' AS link, CASE WHEN $tab = 'Demandes' THEN TRUE ELSE FALSE END AS active;

-- ===== Onglet AIRES (validées) =====
SELECT 'button' as component WHERE coalesce($tab, 'Aires') = 'Aires';
SELECT 'Nouveau point de covoiturage' as title, '/aires/form.sql' as link, 'plus' as icon, 'teal' as color WHERE coalesce($tab, 'Aires') = 'Aires';

SELECT 'list' as component, 'Aires de covoiturage' as title, 'Aucune aire pour le moment' as empty_title, TRUE as compact
WHERE coalesce($tab, 'Aires') = 'Aires';
SELECT covoit as title,
  covoit_Lat as latitude,
  covoit_Lon as longitude,
    '/aires/aire_edit.sql?id='||id as edit_link,
    CASE WHEN NOT EXISTS (SELECT 1 FROM arrets WHERE arrets.aire_id = aires.id)
         THEN '/aires/aire_delete.sql?id='||id ELSE NULL END as delete_link
FROM aires WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 1 AND coalesce($tab, 'Aires') = 'Aires'
ORDER BY covoit;

-- ===== Onglet DEMANDES (en attente de validation) =====
SELECT 'list' as component, 'Demandes à valider' as title, 'Aucune demande en attente' as empty_title, TRUE as compact
WHERE $tab = 'Demandes';
SELECT covoit as title,
  'Proposé par ' || coalesce(demandeur, '?') as description,
  covoit_Lat as latitude,
  covoit_Lon as longitude,
    '/aires/aire_edit.sql?id='||id as edit_link,
    '/aires/aire_delete.sql?id='||id as delete_link
FROM aires WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 0 AND $tab = 'Demandes'
ORDER BY id DESC;

 
