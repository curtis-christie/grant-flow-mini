/* ======================================================
  GrantFlow Mini
  003_business_queries.sql

  Purpose:
  Practice SQL Server SELECT queries, joins, aggregates,
  filters, sorting, and portfolio-ready business reports.
====================================================== */ 

USE grant_flow;
GO

/* ======================================================
  Query 1
  Application Detail Report

  Business Question:
  What applications exist, who submitted them, which
  program are they for, which agency owns the program,
  and what is the current status?
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  ap.ApplicantType,
  gp.ProgramName,
  ag.AgencyName,
  s.StatusName,
  a.ProjectTitle,
  a.AmountRequested,
  a.SubmittedAt
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN Agencies AS ag
  ON gp.AgencyId = ag.AgencyId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
ORDER BY
  a.SubmittedAt DESC;

  /* ======================================================
  Query 2
  Applications With Optional Review Data

  Business Question:
  Which applications have been reviewed, and which are
  still missing review data?
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  r.ReviewerName,
  ar.Score,
  ar.Recommendation,
  ar.ReviewedAt
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
LEFT JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId
LEFT JOIN Reviewers AS r
  ON ar.ReviewerId = r.ReviewerId
ORDER BY
  a.ApplicationId;

  /* ======================================================
  Query 3
  Applications Ready For Review

  Business Question:
  Which applications are submitted or currently in review?
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  a.AmountRequested,
  a.SubmittedAt
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
WHERE s.StatusName IN ('Submitted', 'In Review')
ORDER BY
  a.SubmittedAt ASC;

/* ======================================================
  Query 4
  Application Count By Status

  Business Question:
  How many applications are currently in each status?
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

  /* ======================================================
  Query 5
  Total Requested Amount By Grant Program

  Business Question:
  How much funding has been requested for each grant
  program?
====================================================== */

SELECT
  gp.ProgramName,
  ag.AgencyName,
  COUNT(a.ApplicationId) AS ApplicationCount,
  SUM(a.AmountRequested) AS TotalRequestedAmount,
  AVG(a.AmountRequested) AS AverageRequestedAmount
FROM GrantPrograms AS gp
INNER JOIN Agencies AS ag
  ON gp.AgencyId = ag.AgencyId
LEFT JOIN Applications AS a
  ON gp.GrantProgramId = a.GrantProgramId
GROUP BY
  gp.ProgramName,
  ag.AgencyName
ORDER BY
  TotalRequestedAmount DESC;

/* ======================================================
  Query 6
  Grant Programs With Most Pending Applications

  Business Question:
  Which grant programs currently have the most applications
  waiting for review or decision?
====================================================== */

SELECT
  gp.ProgramName,
  ag.AgencyName,
  COUNT(a.ApplicationId) AS PendingApplicationCount
FROM GrantPrograms AS gp
INNER JOIN Agencies AS ag
  ON gp.AgencyId = ag.AgencyId
INNER JOIN Applications AS a
  ON gp.GrantProgramId = a.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
WHERE s.StatusName IN ('Submitted', 'In Review')
GROUP BY
  gp.ProgramName,
  ag.AgencyName
ORDER BY
  PendingApplicationCount DESC;

  /* ======================================================
  Query 7
  Average Review Score By Grant Program

  Business Question:
  Which grant programs have the strongest reviewed
  applications on average?
====================================================== */

SELECT
  gp.ProgramName,
  ag.AgencyName,
  COUNT(ar.ApplicationReviewId) AS ReviewCount,
  AVG(CAST(ar.Score AS DECIMAL(5,2))) AS AverageReviewScore
FROM GrantPrograms AS gp
INNER JOIN Agencies AS ag
  ON gp.AgencyId = ag.AgencyId
INNER JOIN Applications AS a
  ON gp.GrantProgramId = a.GrantProgramId
INNER JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId
WHERE ar.Score IS NOT NULL
GROUP BY
  gp.ProgramName,
  ag.AgencyName
ORDER BY
  AverageReviewScore DESC;

  /* ======================================================
  Query 8
  Agencies With Most Awarded Funding

  Business Question:
  Which agencies have awarded the most total funding?
====================================================== */

SELECT
  ag.AgencyName,
  COUNT(aw.AwardId) AS AwardCount,
  SUM(aw.AwardAmount) AS TotalAwardedAmount,
  AVG(aw.AwardAmount) AS AverageAwardAmount
FROM Agencies AS ag
INNER JOIN GrantPrograms AS gp
  ON ag.AgencyId = gp.AgencyId
INNER JOIN Applications AS a
  ON gp.GrantProgramId = a.GrantProgramId
INNER JOIN Awards AS aw
  ON a.ApplicationId = aw.ApplicationId
GROUP BY
  ag.AgencyName
ORDER BY
  TotalAwardedAmount DESC;

  /* ======================================================
  Query 9
  Award Payment Summary

  Business Question:
  For each award, how much was awarded, how much has
  been paid, and how much remains?
====================================================== */

SELECT
  aw.AwardId,
  ap.ApplicantName,
  gp.ProgramName,
  aw.AwardAmount,
  COALESCE(SUM(p.PaymentAmount), 0) AS TotalPaidAmount,
  aw.AwardAmount - COALESCE(SUM(p.PaymentAmount), 0) AS RemainingAmount
FROM Awards AS aw
INNER JOIN Applications AS a
  ON aw.ApplicationId = a.ApplicationId
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
LEFT JOIN Payments AS p
  ON aw.AwardId = p.AwardId
GROUP BY
  aw.AwardId,
  ap.ApplicantName,
  gp.ProgramName,
  aw.AwardAmount
ORDER BY
  RemainingAmount DESC;

  /* ======================================================
  Query 10
  Applications Missing Reviews

  Business Question:
  Which submitted or in-review applications do not have
  any review records yet?
====================================================== */

SELECT
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  a.SubmittedAt
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
LEFT JOIN ApplicationReviews AS ar
  ON a.ApplicationId = ar.ApplicationId
WHERE
  s.StatusName IN ('Submitted', 'In Review')
  AND ar.ApplicationReviewId IS NULL
ORDER BY
  a.SubmittedAt ASC;

  /* ======================================================
  Optional Query 11
  Top Requested Applications

  Business Question:
  Which applications requested the largest amounts?
====================================================== */

SELECT TOP 5
  a.ApplicationId,
  ap.ApplicantName,
  gp.ProgramName,
  s.StatusName,
  a.ProjectTitle,
  a.AmountRequested
FROM Applications AS a
INNER JOIN Applicants AS ap
  ON a.ApplicantId = ap.ApplicantId
INNER JOIN GrantPrograms AS gp
  ON a.GrantProgramId = gp.GrantProgramId
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
ORDER BY
  a.AmountRequested DESC;