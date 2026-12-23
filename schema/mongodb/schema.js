// academic_marks_db for MongoDB. Run with mongosh against academic_marks_db.
// WARNING: this drops the database first.
// _id holds the same number as the SQL primary key, so results can be compared across all three.
db.dropDatabase();

const id = { bsonType: ["int", "long"] };
const dec = { bsonType: "decimal" };
const str = { bsonType: "string" };
const strOrNull = { bsonType: ["string", "null"] };
const dateOrNull = { bsonType: ["date", "null"] };
const obj = (required, properties) => ({ bsonType: "object", required, properties });
const list = (items) => ({ bsonType: "array", items });

function make(name, required, properties, extraRule) {
  const shape = { $jsonSchema: obj(["_id", ...required], { _id: id, ...properties }) };
  db.createCollection(name, { validator: extraRule ? { $and: [shape, extraRule] } : shape });
}

// app_user
make("app_user", ["name", "email", "password", "role"], {
  name: str, email: str, password: str,
  role: { enum: ["Staff", "System Admin"] },
  reset_token: strOrNull, reset_expire: dateOrNull,
});
db.app_user.createIndex({ email: 1 }, { unique: true });

// student
make("student", ["student_id", "full_name", "intake_program"], {
  student_id: str, full_name: str, intake_program: str,
});
db.student.createIndex({ student_id: 1 }, { unique: true });

// subject, with staff_subject, assessment, criteria, coursework,
// coursework_assessment, clo and clo_criteria embedded inside it
make("subject", ["subject_code", "subject_name", "marking_status", "staff", "assessments", "coursework"], {
  subject_code: str, subject_name: str, marking_status: { bsonType: "int" },
  staff: list(obj(["user_id", "role"], {
    user_id: id, role: { enum: ["Subject Committee", "Lecturer", "Moderator"] },
  })),
  assessments: list(obj(["assessment_id", "assessment_name", "is_group_assessment", "criteria"], {
    assessment_id: id, assessment_name: str, assessment_description: strOrNull,
    is_group_assessment: { bsonType: "bool" },
    criteria: list(obj(["criteria_id", "criteria_name", "total_marks"], {
      criteria_id: id, criteria_name: str, total_marks: dec,
    })),
  })),
  coursework: list(obj(["coursework_id", "coursework_name", "weightage", "assessments", "clos"], {
    coursework_id: id, coursework_name: str, weightage: dec,
    assessments: list(obj(["assessment_id", "weightage"], { assessment_id: id, weightage: dec })),
    clos: list(obj(["clo_id", "clo_code", "criteria_ids"], {
      clo_id: id, clo_code: str, clo_description: strOrNull, criteria_ids: list(id),
    })),
  })),
});
db.subject.createIndex({ subject_code: 1 }, { unique: true });
db.subject.createIndex({ "staff.user_id": 1 });
db.subject.createIndex({ "assessments.assessment_id": 1 });
db.subject.createIndex({ "assessments.criteria.criteria_id": 1 });

// student_subject, with supervisor_assignment embedded
make("student_subject", ["student_id", "subject_id", "term", "year", "status", "supervisors"], {
  student_id: id, subject_id: id, term: str, year: { bsonType: "int" },
  status: { enum: ["Active", "Completed", "Dropped", "Failed"] },
  supervisors: list(obj(["assignment_id", "supervisor_id", "assignment_type"], {
    assignment_id: id, supervisor_id: id,
    assignment_type: { enum: ["Supervisor", "Second Marker", "Moderator"] },
  })),
});
db.student_subject.createIndex({ student_id: 1, subject_id: 1, term: 1, year: 1 }, { unique: true });
db.student_subject.createIndex({ subject_id: 1 });
db.student_subject.createIndex({ "supervisors.supervisor_id": 1 });

// project_group, with group_student embedded
make("project_group", ["assessment_id", "members"], {
  assessment_id: id, detail: strOrNull,
  members: list(obj(["student_subject_id"], { student_subject_id: id, detail: strOrNull })),
});
db.project_group.createIndex({ assessment_id: 1 });
db.project_group.createIndex({ "members.student_subject_id": 1 });

// student_mark. total_marks is copied from the criterion because a MongoDB
// validator can only look at the document being written.
make("student_mark", ["mark", "total_marks", "student_subject_id", "criteria_id", "user_id", "created_at"], {
  mark: { bsonType: "decimal", minimum: 0 }, total_marks: dec,
  student_subject_id: id, criteria_id: id, user_id: id, created_at: { bsonType: "date" },
}, { $expr: { $lte: ["$mark", "$total_marks"] } });
db.student_mark.createIndex({ student_subject_id: 1, criteria_id: 1, user_id: 1 }, { unique: true });
db.student_mark.createIndex({ criteria_id: 1 });
db.student_mark.createIndex({ user_id: 1 });

// grade_schema: _id is the grade letter
db.createCollection("grade_schema", { validator: { $jsonSchema: obj(["_id", "min_mark", "max_mark", "pointer"], {
  _id: str, min_mark: dec, max_mark: dec, pointer: dec,
}) } });

// audit_log
make("audit_log", ["action_type", "timestamp"], {
  user_id: { bsonType: ["int", "long", "null"] }, action_type: str, table_name: strOrNull,
  record_id: { bsonType: ["int", "long", "null"] }, old_value: strOrNull, new_value: strOrNull,
  timestamp: { bsonType: "date" }, ip_address: strOrNull, description: strOrNull,
});
db.audit_log.createIndex({ user_id: 1 });
db.audit_log.createIndex({ timestamp: 1 });

// view_audit_readable
db.createView("view_audit_readable", "audit_log", [
  { $sort: { timestamp: -1 } },
  { $lookup: { from: "app_user", localField: "user_id", foreignField: "_id", as: "u" } },
  { $unwind: { path: "$u", preserveNullAndEmptyArrays: true } },
  { $project: { _id: 0, log_id: "$_id", action_type: 1, table_name: 1, description: 1, timestamp: 1,
      ip_address: 1, user_name: "$u.name", user_role: "$u.role", email: "$u.email" } },
]);

print("Collections: " + db.getCollectionInfos({ type: "collection" }).filter(c => !c.name.startsWith("system.")).length);
