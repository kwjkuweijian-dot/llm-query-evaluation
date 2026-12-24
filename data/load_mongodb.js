// Loads data/csv into MongoDB.
// Run: docker exec -i mongodb_container mongo academic_marks_db < schema/mongodb/schema.js to reset db data.
const fs = require("fs");

// Reads a CSV file into a list of rows. The files have no quoted values.
function read(name) {
  const [header, ...lines] = fs.readFileSync(`data/csv/${name}.csv`, "utf8").trim().split(/\r?\n/);
  const columns = header.split(",");
  return lines.map((line) => {
    const values = line.split(",");
    return Object.fromEntries(columns.map((column, i) => [column, values[i]]));
  });
}

function insert(name, docs) {
  for (let i = 0; i < docs.length; i += 10000) db[name].insertMany(docs.slice(i, i + 10000));
}

function groupBy(rows, column) {
  const groups = {};
  for (const row of rows) (groups[row[column]] ??= []).push(row);
  return groups;
}

insert("app_user", read("app_user").map(({ user_id, ...rest }) => ({ _id: Number(user_id), ...rest })));
insert("student", read("student").map(({ id, ...rest }) => ({ _id: Number(id), ...rest })));

// Subjects hold their own staff, assessments, criteria, coursework and learning outcomes (CLOs)
const criteria = read("criteria");
const criteriaOf = groupBy(criteria, "assessment_id");
const assessmentsOf = groupBy(read("assessment"), "subject_id");
const staffOf = groupBy(read("staff_subject"), "subject_id");
const courseworkOf = groupBy(read("coursework"), "subject_id");
const courseworkAssessmentsOf = groupBy(read("coursework_assessment"), "coursework_id");
const closOf = groupBy(read("clo"), "coursework_id");
const cloCriteriaOf = groupBy(read("clo_criteria"), "clo_id");
insert("subject", read("subject").map((s) => ({
  _id: Number(s.subject_id), subject_code: s.subject_code, subject_name: s.subject_name,
  marking_status: Number(s.marking_status),
  staff: (staffOf[s.subject_id] ?? []).map((x) => ({ user_id: Number(x.user_id), role: x.role })),
  assessments: (assessmentsOf[s.subject_id] ?? []).map((a) => ({
    assessment_id: Number(a.assessment_id), assessment_name: a.assessment_name,
    is_group_assessment: a.is_group_assessment === "1",
    criteria: (criteriaOf[a.assessment_id] ?? []).map((c) => ({
      criteria_id: Number(c.criteria_id), criteria_name: c.criteria_name, total_marks: NumberDecimal(c.total_marks),
    })),
  })),
  coursework: (courseworkOf[s.subject_id] ?? []).map((w) => ({
    coursework_id: Number(w.coursework_id), coursework_name: w.coursework_name, weightage: NumberDecimal(w.weightage),
    assessments: (courseworkAssessmentsOf[w.coursework_id] ?? []).map((a) => ({
      assessment_id: Number(a.assessment_id), weightage: NumberDecimal(a.weightage),
    })),
    clos: (closOf[w.coursework_id] ?? []).map((o) => ({
      clo_id: Number(o.clo_id), clo_code: o.clo_code, clo_description: o.clo_description,
      criteria_ids: (cloCriteriaOf[o.clo_id] ?? []).map((x) => Number(x.criteria_id)),
    })),
  })),
})));

const supervisorsOf = groupBy(read("supervisor_assignment"), "student_subject_id");
insert("student_subject", read("student_subject").map((e) => ({
  _id: Number(e.student_subject_id), student_id: Number(e.student_id), subject_id: Number(e.subject_id),
  term: e.term, year: Number(e.year), status: e.status,
  supervisors: (supervisorsOf[e.student_subject_id] ?? []).map((v) => ({
    assignment_id: Number(v.assignment_id), supervisor_id: Number(v.supervisor_id), assignment_type: v.assignment_type,
  })),
})));

const totalMarks = Object.fromEntries(criteria.map((c) => [c.criteria_id, c.total_marks]));
insert("student_mark", read("student_mark").map((m) => ({
  _id: Number(m.student_mark_id), mark: NumberDecimal(m.mark), total_marks: NumberDecimal(totalMarks[m.criteria_id]),
  student_subject_id: Number(m.student_subject_id), criteria_id: Number(m.criteria_id), user_id: Number(m.user_id),
  created_at: new Date("2025-01-01T00:00:00Z"),
})));

insert("grade_schema", read("grade_schema").map((g) => ({
  _id: g.grade_char, min_mark: NumberDecimal(g.min_mark), max_mark: NumberDecimal(g.max_mark), pointer: NumberDecimal(g.pointer),
})));

insert("audit_log", read("audit_log").map((l) => ({
  _id: Number(l.log_id), user_id: Number(l.user_id), action_type: l.action_type, table_name: l.table_name,
  record_id: Number(l.record_id), timestamp: new Date(l.timestamp.replace(" ", "T") + "Z"),
})));

// These must match the other two databases
const [{ total }] = db.student_mark.aggregate([{ $group: { _id: null, total: { $sum: "$mark" } } }]).toArray();
print("students: " + db.student.countDocuments());
print("enrolments: " + db.student_subject.countDocuments());
print("marks: " + db.student_mark.countDocuments());
print("marks_total: " + total);
const countInside = (name, list) =>
  db[name].aggregate([{ $group: { _id: null, n: { $sum: { $size: list } } } }]).toArray()[0].n;
print("supervisors: " + countInside("student_subject", "$supervisors"));
print("coursework: " + countInside("subject", "$coursework"));
print("audit_rows: " + db.audit_log.countDocuments());
