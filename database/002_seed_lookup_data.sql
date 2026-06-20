/* ======================================================
  GrantFlow Mini
  002_seed_lookup_data.sql

  Purpose:
  Adds required lookup data and sample records.
====================================================== */


/* ======================================================
  Application Statuses
====================================================== */

INSERT INTO ApplicationStatuses (
  StatusName,
  SortOrder,
  IsFinalStatus
)
VALUES
  ('Draft', 1, 0),
  ('Submitted', 2, 0),
  ('In Review', 3, 0),
  ('Approved', 4, 1),
  ('Rejected', 5, 1);


/* ======================================================
  Agencies
====================================================== */

INSERT INTO Agencies (
  AgencyName,
  ContactEmail
)
VALUES
  ('Michigan Arts Council', 'contact@miartscouncil.example'),
  ('Community Housing Fund', 'info@housingfund.example'),
  ('Small Business Recovery Office', 'support@sbro.example');


/* ======================================================
  Grant Programs
====================================================== */

INSERT INTO GrantPrograms (
  AgencyId,
  ProgramName,
  Description,
  MaxAwardAmount,
  OpensAt,
  ClosesAt
)
VALUES
  (
    1,
    'Youth Arts Education Grant',
    'Supports arts education programs for young people.',
    25000.00,
    '2026-01-01',
    '2026-06-30'
  ),
  (
    2,
    'Emergency Housing Support Grant',
    'Provides funding for emergency housing support services.',
    50000.00,
    '2026-02-01',
    '2026-08-31'
  ),
  (
    3,
    'Small Business Recovery Grant',
    'Supports small businesses recovering from economic disruption.',
    15000.00,
    '2026-03-01',
    '2026-09-30'
  );


/* ======================================================
  Applicants
====================================================== */

INSERT INTO Applicants (
  ApplicantName,
  ApplicantType,
  Email,
  Phone
)
VALUES
  ('East Lansing Youth Theater', 'Organization', 'admin@elyt.example', '555-0101'),
  ('GreenPath Housing Initiative', 'Organization', 'contact@greenpath.example', '555-0102'),
  ('Oakwood Small Business Alliance', 'Organization', 'hello@oakwood.example', '555-0103');


/* ======================================================
  Reviewers
====================================================== */

INSERT INTO Reviewers (
  ReviewerName,
  Email
)
VALUES
  ('Jordan Smith', 'jordan.smith@example.com'),
  ('Casey Lee', 'casey.lee@example.com'),
  ('Morgan Patel', 'morgan.patel@example.com');


/* ======================================================
  Applications

  Status IDs:
  1 = Draft
  2 = Submitted
  3 = In Review
  4 = Approved
  5 = Rejected
====================================================== */

INSERT INTO Applications (
  ApplicantId,
  GrantProgramId,
  ApplicationStatusId,
  ProjectTitle,
  ProjectSummary,
  AmountRequested,
  SubmittedAt
)
VALUES
  (
    1,
    1,
    2,
    'After-School Theater Workshops',
    'A program offering theater workshops for middle school students.',
    12000.00,
    '2026-04-01'
  ),
  (
    2,
    2,
    3,
    'Emergency Shelter Expansion',
    'Expansion of temporary shelter capacity for families.',
    40000.00,
    '2026-04-05'
  ),
  (
    3,
    3,
    1,
    'Main Street Recovery Program',
    'Support program for local businesses rebuilding customer traffic.',
    10000.00,
    NULL
  );


/* ======================================================
  Application Reviews
====================================================== */

INSERT INTO ApplicationReviews (
  ApplicationId,
  ReviewerId,
  Score,
  Notes,
  Recommendation
)
VALUES
  (
    2,
    1,
    88,
    'Strong community impact and clear budget.',
    'Approve'
  );


/* ======================================================
  Awards
====================================================== */

INSERT INTO Applications (
  ApplicantId,
  GrantProgramId,
  ApplicationStatusId,
  ProjectTitle,
  ProjectSummary,
  AmountRequested,
  SubmittedAt
)
VALUES
  (
    1,
    2,
    4,
    'Housing Support Arts Outreach',
    'A cross-program community support initiative.',
    8000.00,
    '2026-04-10'
  );

INSERT INTO Awards (
  ApplicationId,
  AwardAmount
)
VALUES
  (4, 7500.00);


/* ======================================================
  Payments
====================================================== */

INSERT INTO Payments (
  AwardId,
  PaymentAmount,
  PaymentNote
)
VALUES
  (1, 2500.00, 'Initial disbursement');