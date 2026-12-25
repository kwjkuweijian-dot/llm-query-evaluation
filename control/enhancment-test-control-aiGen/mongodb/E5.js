db.student_mark.aggregate([
  { $group: { _id: "$student_subject_id", total: { $sum: "$mark" } } },
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "_id", as: "ss" } },
  { $unwind: "$ss" },
  { $setWindowFields: {
      partitionBy: "$ss.subject_id",
      sortBy: { total: -1 },
      output: { position: { $rank: {} } }
  } },
  { $project: { _id: 0, subject_id: "$ss.subject_id", student_subject_id: "$_id", total: 1, position: 1 } }
])
