SELECT log_id, user_id, action_type, timestamp
FROM audit_log
WHERE timestamp >= '2025-03-10' AND timestamp < '2025-03-11';
