db.student_mark.aggregate([
  { $setWindowFields: {
      partitionBy: "$criteria_id",
      output: { avg_mark: { $avg: "$mark" } }
  } },
  { $match: { $expr: { $gt: ["$mark", "$avg_mark"] } } },
  { $project: { _id: 0, student_mark_id: "$_id", student_subject_id: 1, criteria_id: 1, mark: 1 } }
], { allowDiskUse: true })
