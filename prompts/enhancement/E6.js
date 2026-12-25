db.student_subject.aggregate([
  { $lookup: { from: "student_mark", localField: "_id", foreignField: "student_subject_id", as: "sm" } },
  { $unwind: { path: "$sm", preserveNullAndEmptyArrays: true } },
  { $group: {
      _id: { student_subject_id: "$_id", student_id: "$student_id", subject_id: "$subject_id" },
      marks: { $sum: { $cond: [{ $ifNull: ["$sm._id", false] }, 1, 0] } }
  } },
  { $match: { marks: 0 } },
  { $project: { _id: 0, student_subject_id: "$_id.student_subject_id", student_id: "$_id.student_id", subject_id: "$_id.subject_id" } }
])
