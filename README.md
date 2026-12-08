# Homework runner

Public execution infrastructure for independent coursework checks. No grades, student names, email addresses, secrets or confidential tests belong here. Public PRs and logs may persist after branch deletion.

Pilot: verify connector-triggered GitHub Actions before enabling execution of student code. Student submissions must be pinned to a full commit SHA. Run untrusted code in isolated containers without credentials or network access, with resource limits. Never use pull_request_target to execute submissions.
