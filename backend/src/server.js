/* ======================================================
  GrantFlow Mini API
  server.js

  Purpose:
  Serves the Bootstrap frontend and exposes API routes
  for SQL Server data.
====================================================== */

const express = require("express");
const path = require("path");
const { sql, getPool } = require("./db");

const app = express();
const port = process.env.PORT || 3000;

app.use(express.json());

const frontendPath = path.join(__dirname, "../../frontend");
app.use(express.static(frontendPath));

/* ======================================================
  Helpers
====================================================== */

function getSqlErrorMessage(error) {
  return (
    error.originalError?.info?.message ||
    error.precedingErrors?.[0]?.originalError?.info?.message ||
    error.message ||
    "Unexpected database error."
  );
}

function sendServerError(response, error) {
  console.error(error);

  response.status(500).json({
    error: getSqlErrorMessage(error),
  });
}

/* ======================================================
  Health Check
====================================================== */

app.get("/api/health", async (request, response) => {
  try {
    const pool = await getPool();
    const result = await pool.request().query("SELECT 1 AS ok;");

    response.json({
      status: "ok",
      database: result.recordset[0].ok,
    });
  } catch (error) {
    sendServerError(response, error);
  }
});

/* ======================================================
  Lookup Routes
====================================================== */

app.get("/api/grant-programs", async (request, response) => {
  try {
    const pool = await getPool();

    const result = await pool.request().query(`
      SELECT
        GrantProgramId AS grantProgramId,
        ProgramName AS programName
      FROM GrantPrograms
      ORDER BY ProgramName;
    `);

    response.json(result.recordset);
  } catch (error) {
    sendServerError(response, error);
  }
});

app.get("/api/statuses", async (request, response) => {
  try {
    const pool = await getPool();

    const result = await pool.request().query(`
      SELECT
        ApplicationStatusId AS applicationStatusId,
        StatusName AS statusName
      FROM ApplicationStatuses
      ORDER BY SortOrder;
    `);

    response.json(result.recordset);
  } catch (error) {
    sendServerError(response, error);
  }
});

/* ======================================================
  Application Routes
====================================================== */

app.get("/api/applications", async (request, response) => {
  try {
    const pool = await getPool();

    const result = await pool.request().query(`
      SELECT
        a.ApplicationId AS applicationId,
        ap.ApplicantName AS applicantName,
        ap.ApplicantType AS applicantType,
        ap.Email AS email,
        ap.Phone AS phone,
        gp.ProgramName AS grantProgram,
        a.ProjectTitle AS projectTitle,
        a.ProjectSummary AS projectSummary,
        a.AmountRequested AS amountRequested,
        s.StatusName AS status,
        CONVERT(VARCHAR(10), a.SubmittedAt, 23) AS submittedAt,
        latestReview.ReviewerName AS reviewerName,
        latestReview.Score AS score,
        latestReview.Recommendation AS recommendation,
        latestReview.Notes AS reviewNotes,
        CONVERT(VARCHAR(10), latestReview.ReviewedAt, 23) AS reviewedAt
      FROM Applications AS a
      INNER JOIN Applicants AS ap
        ON a.ApplicantId = ap.ApplicantId
      INNER JOIN GrantPrograms AS gp
        ON a.GrantProgramId = gp.GrantProgramId
      INNER JOIN ApplicationStatuses AS s
        ON a.ApplicationStatusId = s.ApplicationStatusId
      OUTER APPLY (
        SELECT TOP 1
          r.ReviewerName,
          ar.Score,
          ar.Recommendation,
          ar.Notes,
          ar.ReviewedAt
        FROM ApplicationReviews AS ar
        INNER JOIN Reviewers AS r
          ON ar.ReviewerId = r.ReviewerId
        WHERE ar.ApplicationId = a.ApplicationId
        ORDER BY ar.ReviewedAt DESC
      ) AS latestReview
      ORDER BY
        a.SubmittedAt DESC,
        a.ApplicationId DESC;
    `);

    response.json(result.recordset);
  } catch (error) {
    sendServerError(response, error);
  }
});

app.post("/api/applications", async (request, response) => {
  const {
    applicantName,
    applicantType,
    email,
    phone,
    grantProgram,
    projectTitle,
    projectSummary,
    amountRequested,
  } = request.body;

  try {
    const pool = await getPool();

    const programResult = await pool
      .request()
      .input("ProgramName", sql.NVarChar(150), grantProgram).query(`
        SELECT
          GrantProgramId
        FROM GrantPrograms
        WHERE ProgramName = @ProgramName;
      `);

    if (programResult.recordset.length === 0) {
      response.status(400).json({
        error: "Grant program does not exist.",
      });
      return;
    }

    const grantProgramId = programResult.recordset[0].GrantProgramId;

    let applicantId;

    const applicantResult = await pool
      .request()
      .input("Email", sql.NVarChar(255), email).query(`
        SELECT
          ApplicantId
        FROM Applicants
        WHERE Email = @Email;
      `);

    if (applicantResult.recordset.length > 0) {
      applicantId = applicantResult.recordset[0].ApplicantId;
    } else {
      const newApplicantResult = await pool
        .request()
        .input("ApplicantName", sql.NVarChar(150), applicantName)
        .input("ApplicantType", sql.NVarChar(50), applicantType)
        .input("Email", sql.NVarChar(255), email)
        .input("Phone", sql.NVarChar(30), phone || null).query(`
          INSERT INTO Applicants (
            ApplicantName,
            ApplicantType,
            Email,
            Phone
          )
          OUTPUT INSERTED.ApplicantId
          VALUES (
            @ApplicantName,
            @ApplicantType,
            @Email,
            @Phone
          );
        `);

      applicantId = newApplicantResult.recordset[0].ApplicantId;
    }

    const createResult = await pool
      .request()
      .input("ApplicantId", sql.Int, applicantId)
      .input("GrantProgramId", sql.Int, grantProgramId)
      .input("ProjectTitle", sql.NVarChar(200), projectTitle)
      .input("ProjectSummary", sql.NVarChar(2000), projectSummary || null)
      .input(
        "AmountRequested",
        sql.Decimal(12, 2),
        Number(amountRequested),
      )
      .execute("dbo.CreateApplication");

    response.status(201).json({
      applicationId: createResult.recordset[0].NewApplicationId,
    });
  } catch (error) {
    response.status(400).json({
      error: getSqlErrorMessage(error),
    });
  }
});

/* ======================================================
  Review Routes
====================================================== */

app.put(
  "/api/applications/:applicationId/review",
  async (request, response) => {
    const applicationId = Number(request.params.applicationId);

    const {
      reviewerName,
      reviewerEmail,
      score,
      recommendation,
      reviewNotes,
      newStatus,
    } = request.body;

    try {
      const pool = await getPool();

      const result = await pool
        .request()
        .input("ApplicationId", sql.Int, applicationId)
        .input("ReviewerName", sql.NVarChar(150), reviewerName)
        .input("ReviewerEmail", sql.NVarChar(255), reviewerEmail)
        .input("Score", sql.Int, Number(score))
        .input("Recommendation", sql.NVarChar(50), recommendation)
        .input("Notes", sql.NVarChar(2000), reviewNotes)
        .input("StatusName", sql.NVarChar(50), newStatus)
        .execute("dbo.SaveApplicationReview");

      response.json(result.recordset[0]);
    } catch (error) {
      response.status(400).json({
        error: getSqlErrorMessage(error),
      });
    }
  },
);

/* ======================================================
  Start Server
====================================================== */

app.listen(port, () => {
  console.log(`GrantFlow Mini running at http://localhost:${port}`);
});
