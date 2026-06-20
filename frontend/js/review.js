/* ======================================================
  GrantFlow Mini
  review.js

  Purpose:
  Handles application review workflow, status updates,
  reviewer notes, score entry, filtering, and table
  rendering.
====================================================== */

/* ======================================================
  Sample Data

  Later, this data would come from SQL Server through
  a backend API.
====================================================== */

let applications = [];

/* ======================================================
  DOM References
====================================================== */

const applicationsTableBody = document.querySelector(
  "#applicationsTableBody",
);
const emptyState = document.querySelector("#emptyState");
const statusFilter = document.querySelector("#statusFilter");

const noSelectionMessage = document.querySelector("#noSelectionMessage");
const reviewPanel = document.querySelector("#reviewPanel");
const reviewForm = document.querySelector("#reviewForm");

const selectedApplicationId = document.querySelector(
  "#selectedApplicationId",
);
const selectedProjectTitle = document.querySelector(
  "#selectedProjectTitle",
);
const selectedApplicantName = document.querySelector(
  "#selectedApplicantName",
);
const selectedGrantProgram = document.querySelector(
  "#selectedGrantProgram",
);

const reviewerName = document.querySelector("#reviewerName");
const score = document.querySelector("#score");
const recommendation = document.querySelector("#recommendation");
const newStatus = document.querySelector("#newStatus");
const reviewNotes = document.querySelector("#reviewNotes");
const reviewSavedAlert = document.querySelector("#reviewSavedAlert");
const reviewerEmail = document.querySelector("#reviewerEmail");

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

function findApplicationById(applicationId) {
  return applications.find((application) => {
    return application.applicationId === applicationId;
  });
}

/* ======================================================
  Render Functions
====================================================== */

function renderApplications() {
  const filteredApplications = getFilteredApplications();

  applicationsTableBody.innerHTML = "";

  if (filteredApplications.length === 0) {
    emptyState.classList.remove("d-none");
    return;
  }

  emptyState.classList.add("d-none");

  filteredApplications.forEach((application) => {
    const row = document.createElement("tr");

    row.innerHTML = `
      <td>${application.applicantName}</td>
      <td>${application.projectTitle}</td>
      <td>${formatCurrency(application.amountRequested)}</td>
      <td>
        <span class="badge badge-status ${getStatusBadgeClass(application.status)}">
          ${application.status}
        </span>
      </td>
      <td>
        <button
          type="button"
          class="btn btn-sm btn-outline-primary"
          data-application-id="${application.applicationId}"
        >
          Select
        </button>
      </td>
    `;

    applicationsTableBody.appendChild(row);
  });
}

function showReviewPanel(application) {
  noSelectionMessage.classList.add("d-none");
  reviewPanel.classList.remove("d-none");
  reviewSavedAlert.classList.add("d-none");

  selectedApplicationId.value = application.applicationId;
  selectedProjectTitle.textContent = application.projectTitle;
  selectedApplicantName.textContent = application.applicantName;
  selectedGrantProgram.textContent = application.grantProgram;

  reviewerName.value = application.reviewerName || "";
  reviewerEmail.value = "";
  score.value = application.score || "";
  recommendation.value = application.recommendation || "";
  newStatus.value =
    application.status === "Submitted" ? "In Review" : application.status;
  reviewNotes.value = application.reviewNotes || "";

  reviewForm.classList.remove("was-validated");
}

/* ======================================================
  Update Helpers
====================================================== */

async function updateApplicationReview(formData) {
  const applicationId = Number(formData.get("selectedApplicationId"));

  await fetchJson(`/api/applications/${applicationId}/review`, {
    method: "PUT",
    headers: {
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      reviewerName: formData.get("reviewerName").trim(),
      reviewerEmail: formData.get("reviewerEmail").trim(),
      score: Number(formData.get("score")),
      recommendation: formData.get("recommendation"),
      newStatus: formData.get("newStatus"),
      reviewNotes: formData.get("reviewNotes").trim(),
    }),
  });
}

/* ======================================================
  Event Handlers
====================================================== */

applicationsTableBody.addEventListener("click", (event) => {
  const selectButton = event.target.closest("button[data-application-id]");

  if (!selectButton) {
    return;
  }

  const applicationId = Number(selectButton.dataset.applicationId);
  const application = findApplicationById(applicationId);

  if (!application) {
    return;
  }

  showReviewPanel(application);
});

statusFilter.addEventListener("change", () => {
  renderApplications();
});

recommendation.addEventListener("change", () => {
  if (recommendation.value === "Approve") {
    newStatus.value = "Approved";
    return;
  }

  if (recommendation.value === "Reject") {
    newStatus.value = "Rejected";
    return;
  }

  if (recommendation.value === "Needs More Info") {
    newStatus.value = "In Review";
  }
});

reviewForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  event.stopPropagation();

  if (!reviewForm.checkValidity()) {
    reviewForm.classList.add("was-validated");
    return;
  }

  const formData = new FormData(reviewForm);

  try {
    await updateApplicationReview(formData);
    await loadApplications();

    reviewForm.classList.remove("was-validated");
    reviewSavedAlert.classList.remove("d-none");
  } catch (error) {
    alert(error.message);
  }
});

/* ======================================================
  Initial Render
====================================================== */

loadApplications();
