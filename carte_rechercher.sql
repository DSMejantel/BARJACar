-- Recherche carte : convertit le POST du formulaire en URL GET pour l'onglet 1
-- (les coordonnées doivent être dans l'URL pour être relues par $c_lat / $c_lon / $user_search_C).
SELECT 'redirect' AS component,
  '/index.sql?tab=1'
  || CASE WHEN coalesce(NULLIF(:c_lat, ''), '') <> '' AND coalesce(NULLIF(:c_lon, ''), '') <> ''
          THEN '&c_lat=' || :c_lat
            || '&c_lon=' || :c_lon
            || '&user_search_C=' || sqlpage.url_encode(coalesce(:user_search_C, ''))
          ELSE '' END AS link;
