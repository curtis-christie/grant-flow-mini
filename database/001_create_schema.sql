/* ======================================================
  GrantFlow Mini
  001_create_schema.sql

  Purpose:
  Creates the core database schema for a small
  grant-management workflow.
====================================================== */


/* ======================================================
  Safety Reset

  Note:
  Drop child tables before parent tables because of
  foreign key relationships.
====================================================== */

DROP TABLE IF EXISTS Payments;
DROP TABLE IF EXISTS Awards;
DROP TABLE IF EXISTS ApplicationReviews;
DROP TABLE IF EXISTS Reviewers;
DROP TABLE IF EXISTS Applications;
DROP TABLE IF EXISTS ApplicationStatuses;
DROP TABLE IF EXISTS Applicants;
DROP TABLE IF EXISTS GrantPrograms;
DROP TABLE IF EXISTS Agencies;


/* ======================================================
  Agencies

  An agency manages one or more grant programs.
====================================================== */

CREATE TABLE Agencies (
  AgencyId INT IDENTITY(1,1) NOT NULL,
  AgencyName NVARCHAR(150) NOT NULL,
  ContactEmail NVARCHAR(255) NULL,
  CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Agencies_CreatedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_Agencies PRIMARY KEY (AgencyId),
  CONSTRAINT UQ_Agencies_AgencyName UNIQUE (AgencyName)
);


/* ======================================================
  GrantPrograms

  A grant program belongs to an agency.
====================================================== */

CREATE TABLE GrantPrograms (
  GrantProgramId INT IDENTITY(1,1) NOT NULL,
  AgencyId INT NOT NULL,
  ProgramName NVARCHAR(150) NOT NULL,
  Description NVARCHAR(1000) NULL,
  MaxAwardAmount DECIMAL(12,2) NOT NULL,
  OpensAt DATE NULL,
  ClosesAt DATE NULL,
  CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_GrantPrograms_CreatedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_GrantPrograms PRIMARY KEY (GrantProgramId),

  CONSTRAINT FK_GrantPrograms_Agencies
    FOREIGN KEY (AgencyId)
    REFERENCES Agencies(AgencyId),

  CONSTRAINT CK_GrantPrograms_MaxAwardAmount
    CHECK (MaxAwardAmount > 0),

  CONSTRAINT CK_GrantPrograms_OpenCloseDates
    CHECK (ClosesAt IS NULL OR OpensAt IS NULL OR ClosesAt >= OpensAt),

  CONSTRAINT UQ_GrantPrograms_Agency_ProgramName
    UNIQUE (AgencyId, ProgramName)
);


/* ======================================================
  Applicants

  An applicant is a person or organization that submits
  grant applications.
====================================================== */

CREATE TABLE Applicants (
  ApplicantId INT IDENTITY(1,1) NOT NULL,
  ApplicantName NVARCHAR(150) NOT NULL,
  ApplicantType NVARCHAR(50) NOT NULL,
  Email NVARCHAR(255) NOT NULL,
  Phone NVARCHAR(30) NULL,
  CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Applicants_CreatedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_Applicants PRIMARY KEY (ApplicantId),

  CONSTRAINT CK_Applicants_ApplicantType
    CHECK (ApplicantType IN ('Individual', 'Organization')),

  CONSTRAINT UQ_Applicants_Email UNIQUE (Email)
);


/* ======================================================
  ApplicationStatuses

  Lookup table for valid application statuses.
====================================================== */

CREATE TABLE ApplicationStatuses (
  ApplicationStatusId INT IDENTITY(1,1) NOT NULL,
  StatusName NVARCHAR(50) NOT NULL,
  SortOrder INT NOT NULL,
  IsFinalStatus BIT NOT NULL CONSTRAINT DF_ApplicationStatuses_IsFinalStatus DEFAULT 0,

  CONSTRAINT PK_ApplicationStatuses PRIMARY KEY (ApplicationStatusId),
  CONSTRAINT UQ_ApplicationStatuses_StatusName UNIQUE (StatusName),
  CONSTRAINT UQ_ApplicationStatuses_SortOrder UNIQUE (SortOrder)
);


/* ======================================================
  Applications

  An application connects an applicant to a grant program.
====================================================== */

CREATE TABLE Applications (
  ApplicationId INT IDENTITY(1,1) NOT NULL,
  ApplicantId INT NOT NULL,
  GrantProgramId INT NOT NULL,
  ApplicationStatusId INT NOT NULL,
  ProjectTitle NVARCHAR(200) NOT NULL,
  ProjectSummary NVARCHAR(2000) NULL,
  AmountRequested DECIMAL(12,2) NOT NULL,
  SubmittedAt DATETIME2 NULL,
  CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Applications_CreatedAt DEFAULT SYSUTCDATETIME(),
  UpdatedAt DATETIME2 NULL,

  CONSTRAINT PK_Applications PRIMARY KEY (ApplicationId),

  CONSTRAINT FK_Applications_Applicants
    FOREIGN KEY (ApplicantId)
    REFERENCES Applicants(ApplicantId),

  CONSTRAINT FK_Applications_GrantPrograms
    FOREIGN KEY (GrantProgramId)
    REFERENCES GrantPrograms(GrantProgramId),

  CONSTRAINT FK_Applications_ApplicationStatuses
    FOREIGN KEY (ApplicationStatusId)
    REFERENCES ApplicationStatuses(ApplicationStatusId),

  CONSTRAINT CK_Applications_AmountRequested
    CHECK (AmountRequested > 0),

  CONSTRAINT UQ_Applications_Applicant_GrantProgram
    UNIQUE (ApplicantId, GrantProgramId)
);


/* ======================================================
  Reviewers

  A reviewer evaluates submitted applications.
====================================================== */

CREATE TABLE Reviewers (
  ReviewerId INT IDENTITY(1,1) NOT NULL,
  ReviewerName NVARCHAR(150) NOT NULL,
  Email NVARCHAR(255) NOT NULL,
  CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Reviewers_CreatedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_Reviewers PRIMARY KEY (ReviewerId),
  CONSTRAINT UQ_Reviewers_Email UNIQUE (Email)
);


/* ======================================================
  ApplicationReviews

  Stores review notes and scores for applications.
====================================================== */

CREATE TABLE ApplicationReviews (
  ApplicationReviewId INT IDENTITY(1,1) NOT NULL,
  ApplicationId INT NOT NULL,
  ReviewerId INT NOT NULL,
  Score INT NULL,
  Notes NVARCHAR(2000) NULL,
  Recommendation NVARCHAR(50) NULL,
  ReviewedAt DATETIME2 NOT NULL CONSTRAINT DF_ApplicationReviews_ReviewedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_ApplicationReviews PRIMARY KEY (ApplicationReviewId),

  CONSTRAINT FK_ApplicationReviews_Applications
    FOREIGN KEY (ApplicationId)
    REFERENCES Applications(ApplicationId),

  CONSTRAINT FK_ApplicationReviews_Reviewers
    FOREIGN KEY (ReviewerId)
    REFERENCES Reviewers(ReviewerId),

  CONSTRAINT CK_ApplicationReviews_Score
    CHECK (Score IS NULL OR Score BETWEEN 1 AND 100),

  CONSTRAINT CK_ApplicationReviews_Recommendation
    CHECK (Recommendation IS NULL OR Recommendation IN ('Approve', 'Reject', 'Needs More Info')),

  CONSTRAINT UQ_ApplicationReviews_Application_Reviewer
    UNIQUE (ApplicationId, ReviewerId)
);


/* ======================================================
  Awards

  An award is created only for an approved application.
====================================================== */

CREATE TABLE Awards (
  AwardId INT IDENTITY(1,1) NOT NULL,
  ApplicationId INT NOT NULL,
  AwardAmount DECIMAL(12,2) NOT NULL,
  AwardedAt DATETIME2 NOT NULL CONSTRAINT DF_Awards_AwardedAt DEFAULT SYSUTCDATETIME(),

  CONSTRAINT PK_Awards PRIMARY KEY (AwardId),

  CONSTRAINT FK_Awards_Applications
    FOREIGN KEY (ApplicationId)
    REFERENCES Applications(ApplicationId),

  CONSTRAINT CK_Awards_AwardAmount
    CHECK (AwardAmount > 0),

  CONSTRAINT UQ_Awards_Application UNIQUE (ApplicationId)
);


/* ======================================================
  Payments

  Payments are disbursements made against an award.
====================================================== */

CREATE TABLE Payments (
  PaymentId INT IDENTITY(1,1) NOT NULL,
  AwardId INT NOT NULL,
  PaymentAmount DECIMAL(12,2) NOT NULL,
  PaidAt DATETIME2 NOT NULL CONSTRAINT DF_Payments_PaidAt DEFAULT SYSUTCDATETIME(),
  PaymentNote NVARCHAR(500) NULL,

  CONSTRAINT PK_Payments PRIMARY KEY (PaymentId),

  CONSTRAINT FK_Payments_Awards
    FOREIGN KEY (AwardId)
    REFERENCES Awards(AwardId),

  CONSTRAINT CK_Payments_PaymentAmount
    CHECK (PaymentAmount > 0)
);