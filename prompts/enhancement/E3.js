db.subject.aggregate([
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $match: { status: "Active" } }], as: "active" } },
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $match: { status: "Completed" } }], as: "completed" } },
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $match: { status: "Dropped" } }], as: "dropped" } },
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $match: { status: "Failed" } }], as: "failed" } },
  { $project: { _id: 0, subject_code: 1,
      active: { $size: "$active" }, completed: { $size: "$completed" },
      dropped: { $size: "$dropped" }, failed: { $size: "$failed" } } }
])
