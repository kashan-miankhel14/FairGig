# Azure deployment

FairGig is prepared for Azure Container Apps. Azure Container Registry stores the seven images, Container Apps runs the services, and Log Analytics collects container logs. Supabase remains the managed PostgreSQL/auth data store.

## One-time Azure setup

```bash
az login
az group create --name fairgig-rg --location eastus
az deployment group create \
  --resource-group fairgig-rg \
  --template-file infra/registry.bicep \
  --parameters acrName=<globally-unique-acr-name>
```

Build and push the images to the registry returned by the deployment:

```bash
az acr login --name <globally-unique-acr-name>
TAG=$(git rev-parse --short HEAD)
az acr build --registry <globally-unique-acr-name> --image fairgig-auth:$TAG -f docker/auth_service/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-earnings:$TAG -f docker/earnings_service/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-anomaly:$TAG -f docker/anomaly_service/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-analytics:$TAG -f docker/analytics_service/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-grievance:$TAG -f docker/grievance_service/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-certificate:$TAG -f docker/certificate_renderer/Dockerfile .
az acr build --registry <globally-unique-acr-name> --image fairgig-frontend:$TAG \
  --build-arg NEXT_PUBLIC_SUPABASE_URL="$NEXT_PUBLIC_SUPABASE_URL" \
  --build-arg NEXT_PUBLIC_SUPABASE_ANON_KEY="$NEXT_PUBLIC_SUPABASE_ANON_KEY" \
  -f docker/frontend/Dockerfile .
```

Deploy the apps and secrets:

```bash
az deployment group create \
  --resource-group fairgig-rg \
  --template-file infra/main.bicep \
  --parameters acrName=<globally-unique-acr-name> imageTag=$TAG \
    postgresUrl="$POSTGRES_URL" \
    supabaseUrl="$SUPABASE_URL" \
    supabaseAnonKey="$NEXT_PUBLIC_SUPABASE_ANON_KEY" \
    supabaseServiceKey="$SUPABASE_SERVICE_KEY" \
    jwtSecret="$SUPABASE_JWT_SECRET"
```

The deployment returns `frontendUrl`. Backend apps have external ingress so the Next.js server-side proxy can reach them; users only call the frontend origin. For production, add a custom domain and HTTPS enforcement through Azure Container Apps, then restrict backend ingress to internal networking when your Azure network design is ready.

## GitHub Actions

The workflow at `.github/workflows/deploy.yml` performs the same process on pushes to `main`. Configure these repository secrets:

- `AZURE_CREDENTIALS`: service-principal JSON accepted by `azure/login`.
- `AZURE_RESOURCE_GROUP`, `AZURE_LOCATION`, `AZURE_ACR_NAME`.
- `POSTGRES_URL`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY`, `SUPABASE_JWT_SECRET`.
- `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`.
