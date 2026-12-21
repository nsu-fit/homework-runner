SELECT 'bad_duration '||count(*) FROM lesson WHERE duration IS NULL OR duration<=0;
SELECT 'missing_date_time '||count(*) FROM lesson WHERE lesson_date IS NULL OR start_time IS NULL;
SELECT 'unqualified_teacher '||count(*) FROM lesson l WHERE NOT EXISTS (SELECT 1 FROM teacher_subject ts WHERE ts.teacher_id=l.teacher_id AND ts.subject_id=l.subject_id);
SELECT 'lessons_no_students '||count(*) FROM lesson l WHERE NOT EXISTS (SELECT 1 FROM attendance a WHERE a.lesson_id=l.lesson_id);
SELECT 'lesson_statuses '||count(DISTINCT status) FROM lesson;
SELECT 'teacher_overlap '||count(*) FROM lesson a JOIN lesson b ON a.teacher_id=b.teacher_id AND a.lesson_date=b.lesson_date AND a.lesson_id<b.lesson_id WHERE a.start_time < b.start_time + b.duration * interval '1 minute' AND b.start_time < a.start_time + a.duration * interval '1 minute';
SELECT 'student_overlap '||count(*) FROM attendance a JOIN attendance b ON a.student_id=b.student_id AND a.lesson_id<b.lesson_id JOIN lesson l ON l.lesson_id=a.lesson_id JOIN lesson r ON r.lesson_id=b.lesson_id WHERE l.lesson_date=r.lesson_date AND l.start_time < r.start_time + r.duration * interval '1 minute' AND r.start_time < l.start_time + l.duration * interval '1 minute';
