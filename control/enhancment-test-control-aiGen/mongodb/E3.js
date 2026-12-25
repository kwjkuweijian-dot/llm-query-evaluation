db.subject.aggregate([
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id",
      pipeline: [{ $group: {
        _id: null,
        active: { $sum: { $cond: [{ $eq: ["$status", "Active"] }, 1, 0] } },
        completed: { $sum: { $cond: [{ $eq: ["$status", "Completed"] }, 1, 0] } },
        dropped: { $sum: { $cond: [{ $eq: ["$status", "Dropped"] }, 1, 0] } },
        failed: { $sum: { $cond: [{ $eq: ["$status", "Failed"] }, 1, 0] } }
      } }], as: "n" } },
  { $project: { _id: 0, subject_code: 1,
      active: { $ifNull: [{ $first: "$n.active" }, 0] },
      completed: { $ifNull: [{ $first: "$n.completed" }, 0] },
      dropped: { $ifNull: [{ $first: "$n.dropped" }, 0] },
      failed: { $ifNull: [{ $first: "$n.failed" }, 0] } } }
])
