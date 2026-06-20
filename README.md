# GrantFlow Mini

GrantFlow Mini is a small grant-management application prototype focused on SQL Server, enterprise-style workflows, Bootstrap admin screens, requirements analysis, debugging, and interview-ready documentation.

The project was built to practice the kinds of skills used in configurable grant-management software: relational data modeling, CRUD operations, stored procedures, SQL reports, form-heavy interfaces, workflow status changes, validation, and clear technical communication.

## Project Goals

- Model a grant-management workflow using SQL Server.
- Create normalized tables with relationships and constraints.
- Write business-focused SQL reports.
- Use stored procedures for important workflow operations.
- Build Bootstrap application intake and review screens.
- Document requirements, assumptions, edge cases, and tests.
- Practice debugging and code review communication.

## Core Features

- Create grant programs.
- Create applicants.
- Submit applications.
- Assign application statuses:
  - Draft
  - Submitted
  - In Review
  - Approved
  - Rejected
- Add reviewer notes, scores, and recommendations.
- Generate SQL reports.
- Build Bootstrap admin pages.
- Use stored procedures for important operations.
- Include requirements documentation and test checklist.

## Tech Stack

- SQL Server
- T-SQL
- HTML
- CSS
- Bootstrap
- JavaScript
- Optional future extension: ASP.NET MVC / C# / VB.NET

## Project Structure

```text
GrantFlowMini/
  database/
    000_create_database.sql
    001_create_schema.sql
    002_seed_lookup_data.sql
    003_business_queries.sql
    004_crud_and_stored_procedures.sql
    005_indexes_and_debugging.sql
    006_debugging_practice.sql

  frontend/
    index.html
    review.html
    css/
      styles.css
    js/
      app.js
      review.js

  backend/
    .env
    .env.example
    package.json
    /src
      db.js
      server.js

  README.md
```

## Database Setup

The database name used in this project is:

grant_flow

### Run the SQL files in this order:

1. database/000_create_database.sql
2. database/001_create_schema.sql
3. database/002_seed_lookup_data.sql
4. database/003_business_queries.sql
5. database/004_crud_and_stored_procedures.sql
6. database/005_indexes_and_debugging.sql
7. database/006_debugging_practice.sql

### Main Database Tables

- Agencies
- GrantPrograms
- Applicants
- Applications
- ApplicationStatuses
- Reviewers
- ApplicationReviews
- Awards
- Payments

### Important Stored Procedures

- CreateApplication
- UpdateApplicationStatus
- CreateAwardForApprovedApplication
- RecordPayment
- GetAwardSummaryReport
- GetApplicationsReadyForReview

### SQL Reports

The project includes reports for:

- Application details with applicant, program, agency, and status
- Applications with optional review data
- Applications ready for review
- Application counts by status
- Total requested amount by grant program
- Grant programs with the most pending applications
- Average review score by grant program
- Agencies with the most awarded funding
- Award payment summaries
- Applications missing reviews

## Frontend Screens

### Application Intake

The intake screen lets a user submit a grant application using a Bootstrap form. It includes required field validation, email validation, amount validation, application table rendering, status filtering, and date sorting.

### Review Dashboard

The review dashboard lets a reviewer select an application, enter reviewer name, score, recommendation, notes, and update the application status. It uses Bootstrap layout, validation, dynamic table rendering, and status badges.

## Requirements and Testing

The project includes:

- Requirements-to-implementation notes
- Clarifying questions
- User stories
- Acceptance criteria
- Edge cases
- Test checklist
- Bug log
- Code review checklist
- Communication templates

## Known Limitations

- The frontend currently uses local JavaScript data instead of a backend API.
- Authentication and authorization are not implemented.
- Review data is not persisted from the frontend.
- File uploads are not included.
- Full audit history is not implemented.
- The .NET MVC version is documented but not fully built.

## Future Improvements

- Add an ASP.NET MVC or ASP.NET Core backend.
- Connect frontend forms to SQL Server through API endpoints.
- Add authentication and role-based access.
- Add audit history for status changes.
- Add file upload support for grant attachments.
- Add reporting dashboard charts.
- Add automated tests.
