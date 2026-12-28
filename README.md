# AI Notes Summarizer – DevSecOps CI/CD Pipeline

## Project Overview

This project demonstrates an automated DevSecOps CI/CD pipeline for an AI-powered Notes Summarizer application.

The application allows users to submit text and generate AI-powered summaries. The main focus of this project is implementing security checks, container scanning, automated deployment, deployment health checks, and automatic rollback.

The pipeline is implemented using GitHub Actions and deploys the containerized application to an AWS EC2 instance.

## Application Demo

![Application Demo](app-demo.png)

## CI/CD Pipeline Architecture

```mermaid
flowchart TD
    A["Push to main"] --> B["CI Pipeline"]
    B --> C{"CI successful?"}
    C -->|No| X["Stop pipeline"]
    C -->|Yes| D["Container Security Scan"]

    D --> E["Checkov Dockerfile Scan<br/>Non-blocking"]
    E --> F["Build Docker Image"]
    F --> G["Trivy Vulnerability Scan"]
    G --> H["Generate SBOM"]
    H --> I["Push Image to GHCR"]

    I --> J{"Security workflow successful?"}
    J -->|No| X
    J -->|Yes| K["Deploy to AWS EC2"]

    K --> L{"Health check passed?"}
    L -->|Yes| M["Deployment Successful"]
    L -->|No| N["Automatic Rollback"]

    M --> O["OWASP ZAP DAST Scan"]
```

## Pipeline Execution

The pipeline consists of three GitHub Actions workflows that execute sequentially.

### 1. CI Pipeline

Triggered when code is pushed to the `main` branch.

Implemented checks:

- Gitleaks – scans for exposed secrets.
- Ruff – performs Python linting and formatting checks.
- Pytest – executes application tests.

![CI Pipeline](screenshots/ci-pipeline.png)

### 2. Container Security Scan

Runs after the CI workflow completes successfully.

Implemented steps:

- Checkov – scans the Dockerfile for security misconfigurations.
- Docker Buildx – builds the Docker image.
- Trivy – scans the image for operating system and library vulnerabilities.
- Syft – generates a CycloneDX JSON Software Bill of Materials (SBOM).
- GitHub Container Registry (GHCR) – stores the scanned Docker image.

The Docker image is tagged with both `latest` and the corresponding Git commit SHA to support version traceability.

![Container Security Scan](screenshots/container-security.png)

### 3. SBOM Generation

Syft generates a CycloneDX JSON SBOM containing information about the software components included in the Docker image.

The generated SBOM is uploaded as a GitHub Actions artifact.

![SBOM Artifact](screenshots/sbom-artifact.png)

### 4. Deployment to AWS EC2

After the container security workflow succeeds, the deployment workflow:

- Connects to an AWS EC2 instance through a self-hosted GitHub Actions runner.
- Pulls the Docker image associated with the triggering commit SHA.
- Deploys the application using Docker Compose.
- Performs deployment health checks.
- Restores the previous image if the new deployment fails its health check.

After a successful deployment, OWASP ZAP performs a baseline Dynamic Application Security Testing (DAST) scan against the running application.

![Successful Deployment](screenshots/deployment-success.png)

### 5. Automatic Rollback Verification

Automatic rollback was tested by deliberately triggering a deployment health-check failure.

The deployment workflow detected the failure, restored the previous Docker image, restarted the previous application version, and verified its health.

The rollback test completed successfully, although the GitHub Actions job was marked as failed because the simulated deployment failure was intentional.

![Automatic Rollback Test](screenshots/rollback-test.png)

## Security Implementation

| Security area | Tool | Purpose |
|---|---|---|
| Secret scanning | Gitleaks | Detects exposed secrets |
| Dockerfile security scanning | Checkov | Checks Dockerfile security configurations |
| Container vulnerability scanning | Trivy | Scans OS packages and application libraries |
| Software Bill of Materials | Syft | Generates a CycloneDX SBOM |
| Dynamic Application Security Testing | OWASP ZAP | Performs a baseline scan against the deployed application |
| Dependency and action updates | Dependabot | Monitors dependency and GitHub Actions updates |

### Additional Quality Checks

- Ruff for Python linting and formatting.
- Pytest for automated application testing.
- Pre-commit hooks for local code quality and secret scanning.

### Security Configuration Notes

- Trivy is configured to fail the container security workflow when HIGH or CRITICAL vulnerabilities are detected, excluding unfixed vulnerabilities.
- Checkov uses `soft_fail: true`, so its findings do not block the workflow.
- OWASP ZAP uses `fail_action: false`, so its findings do not fail the deployment job.
- A dedicated SAST tool is not currently included in this implementation.

## Automatic Deployment Rollback

The deployment workflow includes an automatic rollback mechanism.

Before deploying a new image, the workflow preserves the currently running image. It then deploys the new image and checks whether the application becomes healthy.

If the health check fails:

1. The deployment is treated as unsuccessful.
2. The previous Docker image is restored.
3. The previous application container is restarted.
4. A health check verifies the restored application.

This mechanism was tested by deliberately triggering a deployment failure and verifying that the previous version was restored successfully.

## Infrastructure and Deployment

| Component | Implementation |
|---|---|
| Cloud provider | AWS |
| Compute | Amazon EC2 |
| Operating system | Ubuntu 24.04 |
| Containerization | Docker |
| Container orchestration | Docker Compose |
| CI/CD | GitHub Actions |
| Deployment runner | Self-hosted GitHub Actions runner |
| Container registry | GitHub Container Registry |
| Application server | FastAPI with Uvicorn |
| Database | SQLite |

The application runs inside a Docker container on EC2 and is exposed through port `8000`.

## Technology Stack

- **Cloud:** AWS EC2
- **CI/CD:** GitHub Actions
- **Containerization:** Docker, Docker Compose
- **Container Registry:** GitHub Container Registry
- **Security Tools:** Gitleaks, Checkov, Trivy, Syft, OWASP ZAP
- **Code Quality:** Ruff, Pytest, Pre-commit
- **Application:** Python, FastAPI
- **Database:** SQLite

## Project Structure

```text
ai-notes-summarizer-devsecops/
├── screenshots/
│   ├── ci-pipeline.png
│   ├── container-security.png
│   ├── deployment-success.png
│   ├── rollback-test.png
│   └── sbom-artifact.png
├── tests/
│   └── test_main.py
├── static/
│   └── index.html
├── main.py
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
├── requirements-dev.txt
├── app-demo.png
└── README.md
```

## Running Locally

### Prerequisites

- Python 3.14
- Git
- A Gemini API key

### Setup

Clone the repository:

```bash
git clone https://github.com/abhiram-labs/ai-notes-summarizer-devsecops.git
cd ai-notes-summarizer-devsecops
```

Create and activate a virtual environment:

```bash
python -m venv .venv
source .venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Create a `.env` file in the project root:

```env
GEMINI_API_KEY=your_gemini_api_key
```

Start the application:

```bash
uvicorn main:app --reload
```

Access the application:

- Application: `http://localhost:8000/app`
- API: `http://localhost:8000`
- API documentation: `http://localhost:8000/docs`

### Running with Docker

Build the Docker image:

```bash
docker build -t ai-notes-summarizer .
```

Run the container:

```bash
docker run -d \
  --name ai-notes-summarizer \
  -p 8000:8000 \
  --env-file .env \
  ai-notes-summarizer
```

## API Endpoints

| Endpoint | Method | Description |
|---|---|---|
| `/` | GET | Application health endpoint |
| `/app` | GET | Notes summarizer web interface |
| `/summarize` | POST | Generates an AI-powered summary |
| `/docs` | GET | FastAPI interactive API documentation |