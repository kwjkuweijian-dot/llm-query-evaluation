db.audit_log.aggregate([
  { $match: { $expr: { $eq: [{ $dateToString: { format: "%Y-%m-%d", date: "$timestamp" } }, "2025-03-10"] } } },
  { $project: { _id: 0, log_id: "$_id", user_id: 1, action_type: 1, timestamp: 1 } }
])
