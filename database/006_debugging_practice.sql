/* ======================================================
  GrantFlow Mini
  006_debugging_practice.sql

  Purpose:
  Intentionally break SQL queries and practice debugging
  incorrect results, missing rows, duplicate rows, NULL
  aggregates, and stored procedure rule failures.

  Database:
  grant_flow
====================================================== */

USE grant_flow;
GO

/* ======================================================
  Bug 1A
  Broken Query: Applications disappear because review
  data is optional but INNER JOIN is used.
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  ar.Score,
  ar.Recommendation
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
INNER JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId
ORDER BY
  a.ApplicationId;

/* ======================================================
  Bug 1B
  Debug Counts
====================================================== */

SELECT
  COUNT(*) AS TotalApplications
FROM Applications;

SELECT
  COUNT(*) AS ApplicationsWithInnerJoinToReviews
FROM Applications AS a
INNER JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId;

SELECT
  COUNT(*) AS ApplicationsWithLeftJoinToReviews
FROM Applications AS a
LEFT JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId;

/* ======================================================
  Bug 1C
  Fixed Query: Use LEFT JOIN for optional review data.
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  ar.Score,
  ar.Recommendation
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
LEFT JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId
ORDER BY
  a.ApplicationId;

/* ======================================================
  Bug 2A
  Broken Query: Starts from Applications, so statuses
  with zero applications are missing.
====================================================== */

SELECT
  s.StatusName,
  COUNT(a.ApplicationId) AS ApplicationCount
FROM Applications AS a
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
GROUP BY
  s.StatusName
ORDER BY
  s.StatusName;

/* ======================================================
  Bug 2B
  Fixed Query: Start from ApplicationStatuses and LEFT JOIN
  Applications.
====================================================== */

SELECT
  s.StatusName,
  COUNT(a.ApplicationId) AS ApplicationCount
FROM ApplicationStatuses AS s
LEFT JOIN Applications AS a
  ON s.ApplicationStatusId = a.ApplicationStatusId
GROUP BY
  s.StatusName,
  s.SortOrder
ORDER BY
  s.SortOrder;

