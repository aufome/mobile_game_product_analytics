-- Calculates D1, D3, and D7 retention by country using standard BigQuery SQL.

WITH daily_installs AS (
    SELECT 
        user_id,
        country,
        DATE(install_date) AS install_dt
    FROM `mobile_game.staging.installs`
),

daily_sessions AS (
    SELECT DISTINCT
        user_id,
        DATE(event_time) AS session_dt
    FROM `mobile_game.staging.sessions`
),

user_activity AS (
    SELECT 
        i.user_id,
        i.country,
        i.install_dt,
        s.session_dt,
        DATE_DIFF(s.session_dt, i.install_dt, DAY) AS days_since_install
    FROM daily_installs i
    LEFT JOIN daily_sessions s 
        ON i.user_id = s.user_id
),

cohort_sizes AS (
    SELECT 
        country,
        COUNT(DISTINCT user_id) AS total_installs
    FROM daily_installs
    GROUP BY country
),

retention_counts AS (
    SELECT 
        country,
        COUNT(DISTINCT CASE WHEN days_since_install = 1 THEN user_id END) AS retained_d1,
        COUNT(DISTINCT CASE WHEN days_since_install = 3 THEN user_id END) AS retained_d3,
        COUNT(DISTINCT CASE WHEN days_since_install = 7 THEN user_id END) AS retained_d7
    FROM user_activity
    GROUP BY country
)

-- Final Mart Output (For Looker to consume)
SELECT 
    c.country,
    c.total_installs,
    r.retained_d1,
    ROUND(SAFE_DIVIDE(r.retained_d1, c.total_installs) * 100, 2) AS d1_retention_pct,
    r.retained_d3,
    ROUND(SAFE_DIVIDE(r.retained_d3, c.total_installs) * 100, 2) AS d3_retention_pct,
    r.retained_d7,
    ROUND(SAFE_DIVIDE(r.retained_d7, c.total_installs) * 100, 2) AS d7_retention_pct
FROM cohort_sizes c
LEFT JOIN retention_counts r ON c.country = r.country
ORDER BY c.total_installs DESC;
