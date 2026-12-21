-- TYPE YOUR SQL QUERY BELOW
-- Database: shiptivity.db (SQLite). Timestamps are Unix seconds, converted with 'unixepoch'.
-- The Kanban board was released on 2018-06-02.

-- PART 1: Create a SQL query that maps out the daily average users before and after the feature change

-- 1a. Daily active users (DAU) for every calendar day, labelled before/after the release.
--     COUNT(DISTINCT user_id) counts each user once per day, even if they logged in several times.
--     The recursive calendar includes days with no logins as 0, so the "before" average isn't inflated.
WITH RECURSIVE calendar(day) AS (
  SELECT date(MIN(login_timestamp), 'unixepoch') FROM login_history
  UNION ALL
  SELECT date(day, '+1 day') FROM calendar
  WHERE day < (SELECT date(MAX(login_timestamp), 'unixepoch') FROM login_history)
),
daily_logins AS (
  SELECT date(login_timestamp, 'unixepoch') AS day,
         COUNT(DISTINCT user_id) AS daily_active_users
  FROM login_history
  GROUP BY day
)
SELECT calendar.day,
       COALESCE(daily_logins.daily_active_users, 0) AS daily_active_users,
       CASE WHEN calendar.day < '2018-06-02' THEN 'before' ELSE 'after' END AS period
FROM calendar
LEFT JOIN daily_logins ON daily_logins.day = calendar.day
ORDER BY calendar.day;

-- 1b. Average daily active users before vs after the release (same calendar logic).
WITH RECURSIVE calendar(day) AS (
  SELECT date(MIN(login_timestamp), 'unixepoch') FROM login_history
  UNION ALL
  SELECT date(day, '+1 day') FROM calendar
  WHERE day < (SELECT date(MAX(login_timestamp), 'unixepoch') FROM login_history)
),
daily_logins AS (
  SELECT date(login_timestamp, 'unixepoch') AS day,
         COUNT(DISTINCT user_id) AS daily_active_users
  FROM login_history
  GROUP BY day
)
SELECT CASE WHEN calendar.day < '2018-06-02' THEN 'before' ELSE 'after' END AS period,
       MIN(calendar.day) AS first_day,
       MAX(calendar.day) AS last_day,
       COUNT(*) AS days,
       ROUND(AVG(COALESCE(daily_logins.daily_active_users, 0)), 2) AS avg_daily_active_users
FROM calendar
LEFT JOIN daily_logins ON daily_logins.day = calendar.day
GROUP BY period
ORDER BY first_day;


-- PART 2: Create a SQL query that indicates the number of status changes by card

-- 2a. Number of status changes per card.
--     Rows with no oldStatus are card creations, not status changes, so they are excluded.
--     LEFT JOIN keeps cards that have never changed status (shown with 0).
SELECT card.id AS card_id,
       card.name AS card_name,
       card.status AS current_status,
       COUNT(card_change_history.id) AS status_changes
FROM card
LEFT JOIN card_change_history
  ON card_change_history.cardID = card.id
 AND card_change_history.oldStatus IS NOT NULL
 AND card_change_history.oldStatus <> card_change_history.newStatus
GROUP BY card.id, card.name, card.status
ORDER BY status_changes DESC, card.id;

-- 2b. Number of status changes per day (the daily view requested in the task).
SELECT date(timestamp, 'unixepoch') AS day,
       COUNT(*) AS status_changes,
       COUNT(DISTINCT cardID) AS cards_changed,
       SUM(CASE WHEN newStatus = 'complete' THEN 1 ELSE 0 END) AS moved_to_complete
FROM card_change_history
WHERE oldStatus IS NOT NULL
  AND oldStatus <> newStatus
GROUP BY day
ORDER BY day;
