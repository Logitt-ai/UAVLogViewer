# UAVLogViewer task runner

project_id := "cs-poc-xdztnelpqrouas7bt2wxrbo"
region := "me-west1"
service_name := "uavlogger"
gcr := "gcr.io/" + project_id
image := gcr + "/" + service_name + ":latest"

# Start webpack dev server
default:
    npm run dev

# Run webpack dev server
dev: default

# Production build
build:
    npm run build

# Run ESLint
lint:
    npm run lint

# Run unit tests
test:
    npm run unit

# Build production Docker image (linux/amd64)
docker-build:
    docker buildx build --platform linux/amd64 -f Dockerfile.prod -t {{image}} .

# Build and push production image to GCR
docker-push:
    docker buildx build --platform linux/amd64 -f Dockerfile.prod -t {{image}} --push .

# Run production image locally on port 8080
docker-run:
    docker run --rm -p 8080:8080 {{image}}

# Full deploy: build, push, and deploy to Cloud Run
deploy: docker-push
    gcloud run deploy {{service_name}} \
        --image {{image}} \
        --project {{project_id}} \
        --region {{region}} \
        --platform managed

# Deploy infrastructure via Terraform
deploy-infra:
    #!/usr/bin/env bash
    cd deployments
    sha=$(git rev-parse --short HEAD)
    terraform apply -auto-approve -var="revision_suffix=${sha}"

# Dry-run Terraform plan
deploy-plan:
    #!/usr/bin/env bash
    cd deployments
    sha=$(git rev-parse --short HEAD)
    terraform plan -var="revision_suffix=${sha}"

# Force a new Cloud Run revision with the current image
deploy-force:
    gcloud run deploy {{service_name}} \
        --image {{image}} \
        --project {{project_id}} \
        --region {{region}} \
        --platform managed

# Show current Cloud Run service status
deploy-status:
    gcloud run services describe {{service_name}} \
        --project {{project_id}} \
        --region {{region}} \
        --platform managed
