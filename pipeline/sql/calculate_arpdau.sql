-- Calculates Daily Active Users (DAU), Daily Revenue, and ARPDAU using standard BigQuery SQL.

WITH daily_dau AS (
    SELECT 
        DATE(event_time) AS event_date,
        COUNT(DISTINCT user_id) AS dau
    FROM `mobile_game.staging.sessions`
    GROUP BY event_date
),

daily_iap_revenue AS (
    SELECT 
        DATE(event_time) AS event_date,
        SUM(revenue_usd) AS iap_revenue
    FROM `mobile_game.staging.purchases`
    GROUP BY event_date
),

daily_ad_revenue AS (
    SELECT 
        DATE(event_time) AS event_date,
        SUM(revenue_usd) AS ad_revenue
    FROM `mobile_game.staging.ad_impressions`
    GROUP BY event_date
),

daily_combined AS (
    SELECT 
        d.event_date,
        d.dau,
        COALESCE(i.iap_revenue, 0) AS iap_revenue,
        COALESCE(a.ad_revenue, 0) AS ad_revenue,
        COALESCE(i.iap_revenue, 0) + COALESCE(a.ad_revenue, 0) AS total_revenue
    FROM daily_dau d
    LEFT JOIN daily_iap_revenue i ON d.event_date = i.event_date
    LEFT JOIN daily_ad_revenue a ON d.event_date = a.event_date
)

-- Final Mart Output (For Looker to consume)
SELECT 
    event_date,
    dau,
    iap_revenue,
    ad_revenue,
    total_revenue,
    ROUND(SAFE_DIVIDE(total_revenue, dau), 4) AS arpdau
FROM daily_combined
ORDER BY event_date DESC;
