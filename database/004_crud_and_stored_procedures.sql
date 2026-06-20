/* ======================================================
  GrantFlow Mini
  004_crud_and_stored_procedures.sql

  Purpose:
  Practice CRUD operations and stored procedures for
  grant-management workflows.

  Database:
  grant_flow
====================================================== */

USE grant_flow;
GO

/* ======================================================
  CRUD 1
  Create Applicant
====================================================== */

INSERT INTO Applicants (
  ApplicantName,
  ApplicantType,
  Email,
  Phone
)
VALUES (
  'Lansing Community Garden Network',
  'Organization',
  'contact@lcgn.example',
  '555-0110'
);

/* ======================================================
  Verify New Applicant
====================================================== */

SELECT
  ApplicantId,
  ApplicantName,
  ApplicantType,
  Email,
  Phone,
  CreatedAt
FROM Applicants
WHERE Email = 'contact@lcgn.example';

/* ======================================================
  CRUD 2
  Read Applicant Applications
====================================================== */

SELECT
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
WHERE ap.ApplicantName = 'East Lansing Youth Theater';

/* ======================================================
  View Status IDs
====================================================== */

SELECT
  ApplicationStatusId,
  StatusName
FROM ApplicationStatuses
ORDER BY SortOrder;

/* ======================================================
  CRUD 3
  Update Application Status

  Example:
  Move ApplicationId 1 to In Review.
====================================================== */

UPDATE Applications
SET
  ApplicationStatusId = (
    SELECT ApplicationStatusId
    FROM ApplicationStatuses
    WHERE StatusName = 'In Review'
  ),
  UpdatedAt = SYSUTCDATETIME()
WHERE ApplicationId = 1;

/* ======================================================
  Verify Application Status Update
====================================================== */

SELECT
  a.ApplicationId,
  a.ProjectTitle,
  s.StatusName,
  a.UpdatedAt
FROM Applications AS a
INNER JOIN ApplicationStatuses AS s
  ON a.ApplicationStatusId = s.ApplicationStatusId
WHERE a.ApplicationId = 1;

SELECT * FROM Applications;

/* ======================================================
  CRUD 4A
  Create Temporary Applicant
====================================================== */

INSERT INTO Applicants (
  ApplicantName,
  ApplicantType,
  Email
)
VALUES (
  'Temporary Test Applicant',
  'Organization',
  'temp@applicant.example'
);

/* ======================================================
  CRUD 4B
  Delete Temporary Applicant
====================================================== */

DELETE FROM Applicants
WHERE Email = 'temp@applicant.example';

/* ======================================================
  Verify Delete
====================================================== */

SELECT
  ApplicantId,
  ApplicantName,
  Email
FROM Applicants
WHERE Email = 'temp@applicant.example';

/* ======================================================
  Stored Procedure 1
  CreateApplication

  Purpose:
  Creates a submitted grant application.
====================================================== */
USE grant_flow;
GO
CREATE OR ALTER PROCEDURE dbo.CreateApplication
  @ApplicantId INT,
  @GrantProgramId INT,
  @ProjectTitle NVARCHAR(200),
  @ProjectSummary NVARCHAR(2000) = NULL,
  @AmountRequested DECIMAL(12,2)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @SubmittedStatusId INT;

  SELECT
    @SubmittedStatusId = ApplicationStatusId
  FROM ApplicationStatuses
  WHERE StatusName = 'Submitted';

  IF @SubmittedStatusId IS NULL
  BEGIN
    RAISERROR('Submitted status does not exist.', 16, 1);
    RETURN;
  END;

  IF NOT EXISTS (
    SELECT 1
    FROM Applicants
    WHERE ApplicantId = @ApplicantId
  )
  BEGIN
    RAISERROR('Applicant does not exist.', 16, 1);
    RETURN;
  END;

  IF NOT EXISTS (
    SELECT 1
    FROM GrantPrograms
    WHERE GrantProgramId = @GrantProgramId
  )
  BEGIN
    RAISERROR('Grant program does not exist.', 16, 1);
    RETURN;
  END;

  IF @AmountRequested <= 0
  BEGIN
    RAISERROR('Amount requested must be greater than zero.', 16, 1);
    RETURN;
  END;

  IF EXISTS (
    SELECT 1
    FROM Applications
    WHERE
      ApplicantId = @ApplicantId
      AND GrantProgramId = @GrantProgramId
  )
  BEGIN
    RAISERROR('Applicant has already applied to this grant program.', 16, 1);
    RETURN;
  END;

  INSERT INTO Applications (
    ApplicantId,
    GrantProgramId,
    ApplicationStatusId,
    ProjectTitle,
    ProjectSummary,
    AmountRequested,
    SubmittedAt
  )
  VALUES (
    @ApplicantId,
    @GrantProgramId,
    @SubmittedStatusId,
    @ProjectTitle,
    @ProjectSummary,
    @AmountRequested,
    SYSUTCDATETIME()
  );

  SELECT
    SCOPE_IDENTITY() AS NewApplicationId;
END;
GO

/* ======================================================
  Execute CreateApplication
====================================================== */

EXEC dbo.CreateApplication
  @ApplicantId = 2,
  @GrantProgramId = 3,
  @ProjectTitle = 'Neighborhood Recovery Support',
  @ProjectSummary = 'Support services for neighborhood recovery efforts.',
  @AmountRequested = 9000.00;

/* ======================================================
  Stored Procedure 2
  UpdateApplicationStatus

  Purpose:
  Updates an application's status using a readable
  status name.
====================================================== */

USE grant_flow;
GO
CREATE OR ALTER PROCEDURE dbo.UpdateApplicationStatus
  @ApplicationId INT,
  @StatusName NVARCHAR(50)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @ApplicationStatusId INT;

  SELECT
    @ApplicationStatusId = ApplicationStatusId
  FROM ApplicationStatuses
  WHERE StatusName = @StatusName;

  IF @ApplicationStatusId IS NULL
  BEGIN
    RAISERROR('Invalid application status.', 16, 1);
    RETURN;
  END;

  IF NOT EXISTS (
    SELECT 1
    FROM Applications
    WHERE ApplicationId = @ApplicationId
  )
  BEGIN
    RAISERROR('Application does not exist.', 16, 1);
    RETURN;
  END;

  UPDATE Applications
  SET
    ApplicationStatusId = @ApplicationStatusId,
    UpdatedAt = SYSUTCDATETIME()
  WHERE ApplicationId = @ApplicationId;

  SELECT
    a.ApplicationId,
    a.ProjectTitle,
    s.StatusName,
    a.UpdatedAt
  FROM Applications AS a
  INNER JOIN ApplicationStatuses AS s
    ON a.ApplicationStatusId = s.ApplicationStatusId
  WHERE a.ApplicationId = @ApplicationId;
END;
GO

/* ======================================================
  Execute UpdateApplicationStatus
====================================================== */

EXEC dbo.UpdateApplicationStatus
  @ApplicationId = 1,
  @StatusName = 'In Review';

  /* ======================================================
  Approve Application
====================================================== */

EXEC dbo.UpdateApplicationStatus
  @ApplicationId = 1,
  @StatusName = 'Approved';

/* ======================================================
  Stored Procedure 3
  CreateAwardForApprovedApplication

  Purpose:
  Creates an award only if the application is approved.
====================================================== */

USE grant_flow;
GO
CREATE OR ALTER PROCEDURE dbo.CreateAwardForApprovedApplication
  @ApplicationId INT,
  @AwardAmount DECIMAL(12,2)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @StatusName NVARCHAR(50);
  DECLARE @AmountRequested DECIMAL(12,2);

  SELECT
    @StatusName = s.StatusName,
    @AmountRequested = a.AmountRequested
  FROM Applications AS a
  INNER JOIN ApplicationStatuses AS s
    ON a.ApplicationStatusId = s.ApplicationStatusId
  WHERE a.ApplicationId = @ApplicationId;

  IF @StatusName IS NULL
  BEGIN
    RAISERROR('Application does not exist.', 16, 1);
    RETURN;
  END;

  IF @StatusName <> 'Approved'
  BEGIN
    RAISERROR('Only approved applications can receive awards.', 16, 1);
    RETURN;
  END;

  IF @AwardAmount <= 0
  BEGIN
    RAISERROR('Award amount must be greater than zero.', 16, 1);
    RETURN;
  END;

  IF @AwardAmount > @AmountRequested
  BEGIN
    RAISERROR('Award amount cannot exceed requested amount.', 16, 1);
    RETURN;
  END;

  IF EXISTS (
    SELECT 1
    FROM Awards
    WHERE ApplicationId = @ApplicationId
  )
  BEGIN
    RAISERROR('This application already has an award.', 16, 1);
    RETURN;
  END;

  INSERT INTO Awards (
    ApplicationId,
    AwardAmount
  )
  VALUES (
    @ApplicationId,
    @AwardAmount
  );

  SELECT
    SCOPE_IDENTITY() AS NewAwardId;
END;
GO

/* ======================================================
  Execute CreateAwardForApprovedApplication
====================================================== */

EXEC dbo.CreateAwardForApprovedApplication
  @ApplicationId = 1,
  @AwardAmount = 10000.00;

/* ======================================================
  Stored Procedure 4
  RecordPayment

  Purpose:
  Records a payment if it does not cause total payments
  to exceed the award amount.
====================================================== */
USE grant_flow
GO
CREATE OR ALTER PROCEDURE dbo.RecordPayment
  @AwardId INT,
  @PaymentAmount DECIMAL(12,2),
  @PaymentNote NVARCHAR(500) = NULL
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @AwardAmount DECIMAL(12,2);
  DECLARE @ExistingPaidAmount DECIMAL(12,2);
  DECLARE @ErrorMessage NVARCHAR(4000);
  DECLARE @ErrorSeverity INT;
  DECLARE @ErrorState INT;

  BEGIN TRY
    BEGIN TRANSACTION;

    SELECT
      @AwardAmount = AwardAmount
    FROM Awards
    WHERE AwardId = @AwardId;

    IF @AwardAmount IS NULL
    BEGIN
      RAISERROR('Award does not exist.', 16, 1);
      ROLLBACK TRANSACTION;
      RETURN;
    END;

    IF @PaymentAmount <= 0
    BEGIN
      RAISERROR('Payment amount must be greater than zero.', 16, 1);
      ROLLBACK TRANSACTION;
      RETURN;
    END;

    SELECT
      @ExistingPaidAmount = COALESCE(SUM(PaymentAmount), 0)
    FROM Payments
    WHERE AwardId = @AwardId;

    IF @ExistingPaidAmount + @PaymentAmount > @AwardAmount
    BEGIN
      RAISERROR('Payment would exceed the awarded amount.', 16, 1);
      ROLLBACK TRANSACTION;
      RETURN;
    END;

    INSERT INTO Payments (
      AwardId,
      PaymentAmount,
      PaymentNote
    )
    VALUES (
      @AwardId,
      @PaymentAmount,
      @PaymentNote
    );

    COMMIT TRANSACTION;

    SELECT
      @AwardId AS AwardId,
      @AwardAmount AS AwardAmount,
      @ExistingPaidAmount + @PaymentAmount AS TotalPaidAmount,
      @AwardAmount - (@ExistingPaidAmount + @PaymentAmount) AS RemainingAmount;
  END TRY
  BEGIN CATCH
    IF @@TRANCOUNT > 0
    BEGIN
      ROLLBACK TRANSACTION;
    END;

    SELECT
      @ErrorMessage = ERROR_MESSAGE(),
      @ErrorSeverity = ERROR_SEVERITY(),
      @ErrorState = ERROR_STATE();

    RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
  END CATCH;
END;
GO

/* ======================================================
  Execute RecordPayment
====================================================== */

EXEC dbo.RecordPayment
  @AwardId = 1,
  @PaymentAmount = 1000.00,
  @PaymentNote = 'Second disbursement';

  /* ======================================================
  Test Payment Exceeding Award
====================================================== */

EXEC dbo.RecordPayment
  @AwardId = 1,
  @PaymentAmount = 999999.00,
  @PaymentNote = 'Invalid oversized payment';

/* ======================================================
  Stored Procedure 5
  GetAwardSummaryReport

  Purpose:
  Returns awarded amount, paid amount, and remaining
  amount for each award.
====================================================== */
USE grant_flow
GO
CREATE OR ALTER PROCEDURE dbo.GetAwardSummaryReport
AS
BEGIN
  SET NOCOUNT ON;

  SELECT
    aw.AwardId,
    ap.ApplicantName,
    gp.ProgramName,
    ag.AgencyName,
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
  INNER JOIN Agencies AS ag
    ON gp.AgencyId = ag.AgencyId
  LEFT JOIN Payments AS p
    ON aw.AwardId = p.AwardId
  GROUP BY
    aw.AwardId,
    ap.ApplicantName,
    gp.ProgramName,
    ag.AgencyName,
    aw.AwardAmount
  ORDER BY
    RemainingAmount DESC;
END;
GO

/* ======================================================
  Execute GetAwardSummaryReport
====================================================== */

EXEC dbo.GetAwardSummaryReport;

/* ======================================================
  Stored Procedure 6
  GetApplicationsReadyForReview

  Purpose:
  Returns submitted or in-review applications.
====================================================== */
USE grant_flow
GO
CREATE OR ALTER PROCEDURE dbo.GetApplicationsReadyForReview
AS
BEGIN
  SET NOCOUNT ON;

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
END;
GO

/* ======================================================
  Execute GetApplicationsReadyForReview
====================================================== */

EXEC dbo.GetApplicationsReadyForReview;