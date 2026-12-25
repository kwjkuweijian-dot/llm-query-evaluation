db.subject.aggregate([
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $count: "n" }], as: "e" } },
  { $project: { _id: 0, subject_code: 1,
      enrolments: { $ifNull: [{ $first: "$e.n" }, 0] },
      staff: { $size: "$staff" },
      criteria: { $sum: { $map: { input: "$assessments", as: "a", in: { $size: "$$a.criteria" } } } } } }
])
