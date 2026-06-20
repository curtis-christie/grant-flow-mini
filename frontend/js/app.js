/* ======================================================
  GrantFlow Mini
  app.js

  Purpose:
  Handles application intake form submission,
  client-side validation, filtering, sorting, and
  table rendering.
====================================================== */

/* ======================================================
  Sample Data
====================================================== */

let applications = [];

let isDateSortAscending = true;

/* ======================================================
  DOM References
====================================================== */

const applicationForm = document.querySelector("#applicationForm");
const resetButton = document.querySelector("#resetButton");
const statusFilter = document.querySelector("#statusFilter");
const sortByDateButton = document.querySelector("#sortByDateButton");
const applicationsTableBody = document.querySelector(
  "#applicationsTableBody",
);
const emptyState = document.querySelector("#emptyState");

/* ======================================================
  API Helpers
====================================================== */

async function fetchJson(url, options = {}) {
  const response = await fetch(url, options);
  const data = await response.json().catch(() => null);

  if (!response.ok) {
    throw new Error(data?.error || "Request failed.");
  }

  return data;
}

async function loadApplications() {
  applications = await fetchJson("/api/applications");
  renderApplications();
}

/* ======================================================
  Formatting Helpers
====================================================== */

function formatCurrency(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
  }).format(value);
}

function formatSubmittedDate(value) {
  if (!value) {
    return "Not submitted";
  }

  const date = new Date(`${value}T00:00:00`);

  return new Intl.DateTimeFormat("en-US", {
    year: "numeric",
    month: "short",
    day: "numeric",
  }).format(date);
}

function getStatusBadgeClass(status) {
  if (status === "Approved") {
    return "text-bg-success";
  }

  if (status === "Rejected") {
    return "text-bg-danger";
  }

  if (status === "In Review") {
    return "text-bg-warning";
  }

  if (status === "Draft") {
    return "text-bg-secondary";
  }

  return "text-bg-primary";
}

/* ======================================================
  Data Helpers
====================================================== */

function getFilteredApplications() {
  const selectedStatus = statusFilter.value;

  if (selectedStatus === "All") {
    return [...applications];
  }

  return applications.filter((application) => {
    return application.status === selectedStatus;
  });
}

function sortApplicationsByDate(applicationList) {
  return [...applicationList].sort(
    (firstApplication, secondApplication) => {
      const firstDate = firstApplication.submittedAt || "1900-01-01";
      const secondDate = secondApplication.submittedAt || "1900-01-01";

      if (isDateSortAscending) {
        return firstDate.localeCompare(secondDate);
      }

      return secondDate.localeCompare(firstDate);
    },
  );
}

/* ======================================================
  Render Functions
====================================================== */

function renderApplications() {
  const filteredApplications = getFilteredApplications();
  const sortedApplications = sortApplicationsByDate(filteredApplications);

  applicationsTableBody.innerHTML = "";

  if (sortedApplications.length === 0) {
    emptyState.classList.remove("d-none");
    return;
  }

  emptyState.classList.add("d-none");

  sortedApplications.forEach((application) => {
    const row = document.createElement("tr");

    row.innerHTML = `
      <td>${application.applicantName}</td>
      <td>${application.grantProgram}</td>
      <td>${application.projectTitle}</td>
      <td>${formatCurrency(application.amountRequested)}</td>
      <td>
        <span class="badge badge-status ${getStatusBadgeClass(application.status)}">
          ${application.status}
        </span>
      </td>
      <td>${formatSubmittedDate(application.submittedAt)}</td>
    `;

    applicationsTableBody.appendChild(row);
  });
}

/* ======================================================
  Form Helpers
====================================================== */

function getApplicationFromForm() {
  const formData = new FormData(applicationForm);

  return {
    applicantName: formData.get("applicantName").trim(),
    applicantType: formData.get("applicantType"),
    email: formData.get("email").trim(),
    phone: formData.get("phone").trim(),
    grantProgram: formData.get("grantProgram"),
    projectTitle: formData.get("projectTitle").trim(),
    projectSummary: formData.get("projectSummary").trim(),
    amountRequested: Number(formData.get("amountRequested")),
    status: "Submitted",
    submittedAt: new Date().toISOString().slice(0, 10),
  };
}

function resetFormValidation() {
  applicationForm.classList.remove("was-validated");
}

/* ======================================================
  Event Handlers
====================================================== */

applicationForm.addEventListener("submit", (event) => {
  event.preventDefault();
  event.stopPropagation();

  if (!applicationForm.checkValidity()) {
    applicationForm.classList.add("was-validated");
    return;
  }

  const newApplication = getApplicationFromForm();

try {
  await fetchJson("/api/applications", {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    body: JSON.stringify(newApplication)
  });

  applicationForm.reset();
  resetFormValidation();
  await loadApplications();
}
catch (error) {
  alert(error.message);
}
});

resetButton.addEventListener("click", () => {
  resetFormValidation();
});

statusFilter.addEventListener("change", () => {
  renderApplications();
});

sortByDateButton.addEventListener("click", () => {
  isDateSortAscending = !isDateSortAscending;
  renderApplications();
});

/* ======================================================
  Initial Render
====================================================== */

loadApplications();
