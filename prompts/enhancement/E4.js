db.subject.aggregate([
  { $lookup: { from: "student_subject", localField: "_id", foreignField: "subject_id", as: "e" } },
  { $unwind: { path: "$e", preserveNullAndEmptyArrays: true } },
  { $unwind: { path: "$staff", preserveNullAndEmptyArrays: true } },
  { $unwind: { path: "$assessments", preserveNullAndEmptyArrays: true } },
  { $unwind: { path: "$assessments.criteria", preserveNullAndEmptyArrays: true } },
  { $group: {
      _id: { subject_id: "$_id", subject_code: "$subject_code" },
      enrolments: { $addToSet: "$e._id" },
      staff: { $addToSet: "$staff.user_id" },
      criteria: { $addToSet: "$assessments.criteria.criteria_id" }
  } },
  { $project: { _id: 0, subject_code: "$_id.subject_code",
      enrolments: { $size: "$enrolments" }, staff: { $size: "$staff" }, criteria: { $size: "$criteria" } } }
])
