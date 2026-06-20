/* ======================================================
  GrantFlow Mini
  007_api_support.sql

  Purpose:
  Adds stored procedures useful for the Node/Express API.

  Database:
  grant_flow
====================================================== */

USE grant_flow;
GO


/* ======================================================
  SaveApplicationReview

  Purpose:
  Creates or updates a review and updates application status.
====================================================== */

IF OBJECT_ID('dbo.SaveApplicationReview', 'P') IS NOT NULL
BEGIN
  DROP PROCEDURE dbo.SaveApplicationReview;
END;
GO

CREATE PROCEDURE dbo.SaveApplicationReview
  @ApplicationId INT,
  @ReviewerName NVARCHAR(150),
  @ReviewerEmail NVARCHAR(255),
  @Score INT,
  @Recommendation NVARCHAR(50),
  @Notes NVARCHAR(2000),
  @StatusName NVARCHAR(50)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @ReviewerId INT;
  DECLARE @ApplicationStatusId INT;

  IF NOT EXISTS (
    SELECT 1
    FROM Applications
    WHERE ApplicationId = @ApplicationId
  )
  BEGIN
    RAISERROR('Application does not exist.', 16, 1);
    RETURN;
  END;

  IF @ReviewerName IS NULL OR LTRIM(RTRIM(@ReviewerName)) = ''
  BEGIN
    RAISERROR('Reviewer name is required.', 16, 1);
    RETURN;
  END;

  IF @ReviewerEmail IS NULL OR LTRIM(RTRIM(@ReviewerEmail)) = ''
  BEGIN
    RAISERROR('Reviewer email is required.', 16, 1);
    RETURN;
  END;

  IF @Score < 1 OR @Score > 100
  BEGIN
    RAISERROR('Score must be between 1 and 100.', 16, 1);
    RETURN;
  END;

  IF @Recommendation NOT IN ('Approve', 'Reject', 'Needs More Info')
  BEGIN
    RAISERROR('Invalid recommendation.', 16, 1);
    RETURN;
  END;

  IF @Notes IS NULL OR LTRIM(RTRIM(@Notes)) = ''
  BEGIN
    RAISERROR('Review notes are required.', 16, 1);
    RETURN;
  END;

  SELECT
    @ApplicationStatusId = ApplicationStatusId
  FROM ApplicationStatuses
  WHERE StatusName = @StatusName;

  IF @ApplicationStatusId IS NULL
  BEGIN
    RAISERROR('Invalid application status.', 16, 1);
    RETURN;
  END;

  SELECT
    @ReviewerId = ReviewerId
  FROM Reviewers
  WHERE Email = @ReviewerEmail;

  IF @ReviewerId IS NULL
  BEGIN
    INSERT INTO Reviewers (
      ReviewerName,
      Email
    )
    VALUES (
      @ReviewerName,
      @ReviewerEmail
    );

    SET @ReviewerId = SCOPE_IDENTITY();
  END;

  IF EXISTS (
    SELECT 1
    FROM ApplicationReviews
    WHERE
      ApplicationId = @ApplicationId
      AND ReviewerId = @ReviewerId
  )
  BEGIN
    UPDATE ApplicationReviews
    SET
      Score = @Score,
      Notes = @Notes,
      Recommendation = @Recommendation,
      ReviewedAt = SYSUTCDATETIME()
    WHERE
      ApplicationId = @ApplicationId
      AND ReviewerId = @ReviewerId;
  END;
  ELSE
  BEGIN
    INSERT INTO ApplicationReviews (
      ApplicationId,
      ReviewerId,
      Score,
      Notes,
      Recommendation
    )
    VALUES (
      @ApplicationId,
      @ReviewerId,
      @Score,
      @Notes,
      @Recommendation
    );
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
    r.ReviewerName,
    ar.Score,
    ar.Recommendation,
    ar.Notes,
    ar.ReviewedAt
  FROM Applications AS a
  INNER JOIN ApplicationStatuses AS s
    ON a.ApplicationStatusId = s.ApplicationStatusId
  INNER JOIN ApplicationReviews AS ar
    ON a.ApplicationId = ar.ApplicationId
  INNER JOIN Reviewers AS r
    ON ar.ReviewerId = r.ReviewerId
  WHERE
    a.ApplicationId = @ApplicationId
    AND r.ReviewerId = @ReviewerId;
END;
GO