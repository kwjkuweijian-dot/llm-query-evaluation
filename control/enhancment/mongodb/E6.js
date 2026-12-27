db.subject.aggregate([
    { $unwind: "$coursework" },
    {
        $addFields: {
            total_assessments: {
                $size: {
                    $setUnion: ["$coursework.assessments.assessment_id", []]
                }
            }
        }
    },
    {
        $match: {
            total_assessments: { $gt: 1 }
        }
    },
    {
        $project: {
            _id: 0,
            subject_name: 1,
            coursework_name: "$coursework.coursework_name",
            total_assessments: 1
        }
    },
    {
        $sort: {
            subject_name: 1,
            coursework_name: 1
        }
    }
]);
