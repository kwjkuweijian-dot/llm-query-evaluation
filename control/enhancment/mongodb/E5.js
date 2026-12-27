db.student_mark.aggregate([
  { $group: { _id: "$student_subject_id", total: { $sum: "$mark" } } },
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "_id", as: "ss" } },
  { $unwind: "$ss" },
  { $group: { _id: "$ss.subject_id", totals: { $push: { student_subject_id: "$_id", total: "$total" } } } },
  { $project: { t: "$totals", totals: 1 } },
  { $unwind: "$t" },
  { $project: {
      _id: 0, subject_id: "$_id", student_subject_id: "$t.student_subject_id", total: "$t.total",
      position: { $add: [1, { $size: { $filter: {
        input: "$totals", as: "o", cond: { $gt: ["$$o.total", "$t.total"] } } } }] }
  } }
])
