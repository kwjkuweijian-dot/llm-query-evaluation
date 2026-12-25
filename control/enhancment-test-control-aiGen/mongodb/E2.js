db.audit_log.aggregate([
  { $match: { timestamp: { $gte: ISODate("2025-03-10T00:00:00Z"), $lt: ISODate("2025-03-11T00:00:00Z") } } },
  { $project: { _id: 0, log_id: "$_id", user_id: 1, action_type: 1, timestamp: 1 } }
])
