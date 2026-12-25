db.student_mark.aggregate([
  { $sort: { student_subject_id: 1 } },
  { $group: { _id: "$student_subject_id" } },
  { $project: { has_mark: { $literal: 1 } } },
  { $unionWith: { coll: "student_subject", pipeline: [{ $project: { student_id: 1, subject_id: 1 } }] } },
  { $group: {
      _id: "$_id",
      has_mark: { $max: "$has_mark" },
      student_id: { $max: "$student_id" },
      subject_id: { $max: "$subject_id" }
  } },
  { $match: { has_mark: null } },
  { $project: { _id: 0, student_subject_id: "$_id", student_id: 1, subject_id: 1 } }
])
