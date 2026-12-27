db.student_mark.aggregate([
  { $lookup: {
      from: "student_mark",
      localField: "criteria_id",
      foreignField: "criteria_id",
      pipeline: [{ $group: { _id: null, avg_mark: { $avg: "$mark" } } }],
      as: "a"
  } },
  { $match: { $expr: { $gt: ["$mark", { $first: "$a.avg_mark" }] } } },
  { $project: { _id: 0, student_mark_id: "$_id", student_subject_id: 1, criteria_id: 1, mark: 1 } }
])
