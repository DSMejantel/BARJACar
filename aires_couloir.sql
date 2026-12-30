-- Table temporaire des aires proches du trajet.
-- Pour chaque aire, calcule sa distance (au carré, en km²) au segment départ -> arrivée.
-- Appelée par run_sql ; paramètres : d_lon, d_lat, a_lon, a_lat, marge_km.
-- Projection plane locale : la longitude est corrigée par le cosinus de la latitude moyenne.
SET latm = (CAST($d_lat AS FLOAT) + CAST($a_lat AS FLOAT)) / 2;
SET kx = cos($latm * 0.0174532925) * 111.32;   -- km par degré de longitude
SET ky = 110.57;                                -- km par degré de latitude
SET Dx = CAST($d_lon AS FLOAT) * $kx;
SET Dy = CAST($d_lat AS FLOAT) * $ky;
SET Ax = CAST($a_lon AS FLOAT) * $kx;
SET Ay = CAST($a_lat AS FLOAT) * $ky;
SET seg2 = ($Ax - $Dx) * ($Ax - $Dx) + ($Ay - $Dy) * ($Ay - $Dy);

CREATE TEMP TABLE IF NOT EXISTS aires_proches (id INTEGER, covoit TEXT, d2 FLOAT);
DELETE FROM aires_proches;

INSERT INTO aires_proches (id, covoit, d2)
SELECT id, covoit, (px - cx) * (px - cx) + (py - cy) * (py - cy)
FROM (
    SELECT id, covoit, px, py,
        $Dx + tc * ($Ax - $Dx) AS cx,
        $Dy + tc * ($Ay - $Dy) AS cy
    FROM (
        SELECT id, covoit, px, py,
            max(0.0, min(1.0,
                CASE WHEN $seg2 < 0.0001 THEN 0.0
                     ELSE ((px - $Dx) * ($Ax - $Dx) + (py - $Dy) * ($Ay - $Dy)) / $seg2 END
            )) AS tc
        FROM (SELECT id, covoit, covoit_Lon * $kx AS px, covoit_Lat * $ky AS py FROM aires WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 1)
    )
);
