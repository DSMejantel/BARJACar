-- Recherche d'adresse sur la carte des aires : convertit le POST (coordonnées remplies par
-- adresse.js) en redirection GET vers l'onglet Aires recentré.
SELECT 'redirect' AS component,
    '/index.sql?tab=5' ||
    CASE WHEN coalesce(NULLIF(:c_lat, ''), '') <> '' AND coalesce(NULLIF(:c_lon, ''), '') <> ''
         THEN '&c_lat=' || :c_lat || '&c_lon=' || :c_lon || '&user_search_C=' || sqlpage.url_encode(coalesce(:user_search_C, ''))
         ELSE '' END AS link;
