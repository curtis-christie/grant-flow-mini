/* ======================================================
  GrantFlow Mini
  005_indexes_and_debugging.sql

  Purpose:
  Practice SQL Server indexing, query inspection,
  execution plans, and debugging techniques.

  Database:
  grant_flow
====================================================== */

USE grant_flow;
GO

/* ======================================================
  Query Measurement Settings

  STATISTICS IO shows page read information.
  STATISTICS TIME shows CPU and elapsed time.
====================================================== */

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

/* ======================================================
  Baseline Query
  Applications Ready For Review
====================================================== */

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
  a.ApplicationId,
  ap.ApplicantName,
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
WHERE s.StatusName IN ('Submitted', 'In Review')
ORDER BY
  a.SubmittedAt ASC;

/* ======================================================
  Index 1
  Applications By Status And Submitted Date

  Supports:
  - Reviewer dashboard
  - Submitted/In Review filters
  - Sorting by SubmittedAt
====================================================== */

CREATE NONCLUSTERED INDEX IX_Applications_Status_SubmittedAt
ON Applications (
  ApplicationStatusId,
  SubmittedAt
)
INCLUDE (
  ApplicantId,
  GrantProgramId,
  ProjectTitle,
  AmountRequested
);
GO

/* ======================================================
  Index 2
  Applications By Grant Program

  Supports:
  - Grant program reports
  - Funding requested by program
  - Pending applications by program
====================================================== */

CREATE NONCLUSTERED INDEX IX_Applications_GrantProgram_Status
ON Applications (
  GrantProgramId,
  ApplicationStatusId
)
INCLUDE (
  AmountRequested,
  SubmittedAt,
  ProjectTitle
);
GO

/* ======================================================
  Index 3
  Payments By Award

  Supports:
  - Award payment summary
  - Total paid amount by award
  - Remaining balance calculations
====================================================== */

CREATE NONCLUSTERED INDEX IX_Payments_AwardId
ON Payments (
  AwardId
)
INCLUDE (
  PaymentAmount,
  PaidAt
);
GO

/* ======================================================
  Index 4
  Reviews By Reviewer

  Supports:
  - Reviewer workload reports
  - Review history by reviewer
====================================================== */

CREATE NONCLUSTERED INDEX IX_ApplicationReviews_ReviewerId
ON ApplicationReviews (
  ReviewerId
)
INCLUDE (
  ApplicationId,
  Score,
  Recommendation,
  ReviewedAt
);
GO

/* ======================================================
  View Indexes
====================================================== */

SELECT
  t.name AS TableName,
  i.name AS IndexName,
  i.type_desc AS IndexType,
  i.is_unique AS IsUnique
FROM sys.indexes AS i
INNER JOIN sys.tables AS t
  ON i.object_id = t.object_id
WHERE t.name IN (
  'Applications',
  'ApplicationReviews',
  'Awards',
  'Payments'
)
ORDER BY
  t.name,
  i.name;

/* ======================================================
  Optimized Query Pattern
  Applications Ready For Review

  Uses ApplicationStatusId after resolving status names.
====================================================== */

DECLARE @SubmittedStatusId INT;
DECLARE @InReviewStatusId INT;

SELECT
  @SubmittedStatusId = ApplicationStatusId
FROM ApplicationStatuses
WHERE StatusName = 'Submitted';

SELECT
  @InReviewStatusId = ApplicationStatusId
FROM ApplicationStatuses
WHERE StatusName = 'In Review';

SELECT
  a.ApplicationId,
  ap.ApplicantName,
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
WHERE a.ApplicationStatusId IN (@SubmittedStatusId, @InReviewStatusId)
ORDER BY
  a.SubmittedAt ASC;