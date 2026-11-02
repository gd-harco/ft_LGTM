# ft_LGTM
A Code Playgound to Wasm application, with a full observability stack following the LGTM principle

## Development environment

Create a Codespace from **Code > Codespaces > Create codespace on main**, or open
the repository locally with Docker and the VS Code Dev Containers extension, then
run **Dev Containers: Reopen in Container**.

The configuration in `.devcontainer/devcontainer.json` provides:

- Go and its development tools for the backend.
- Node.js LTS, npm, pnpm, and Yarn for frontend tooling, without choosing a
  frontend language or framework.
- Docker-in-Docker with Compose and Buildx, using a dedicated daemon rather than
  the host Docker socket. The feature manages daemon startup and stores Docker
  data in named volumes across container rebuilds.
- kubectl, Helm, and Minikube for Kubernetes development. No cluster or
  application services start automatically.

The baseline requests 4 CPUs, 8 GB RAM, and 32 GB storage. Use a larger Codespace
when running Kubernetes alongside the full observability stack.

### Running applications

Ports 3000 and 5173 are forwarded for common frontend development servers, and
8080 for the Go backend. These are conventions, not a framework requirement;
update `forwardPorts` and `portsAttributes` as the application takes shape.
Keep forwarded ports private unless intentional public access is needed.

There are no automatic dependency-install commands yet. Add them once the
backend module and frontend package manager are chosen, using their lockfiles.

### Local Kubernetes (optional)

Start a cluster inside the development container when needed:

```sh
docker info
minikube start --driver=docker --cpus=2 --memory=3072
kubectl get nodes
```

To access a deployed service through the Codespace, run
`kubectl port-forward service/<service-name> 8080:<service-port>` and open the
forwarded 8080 port. Use another local port if the Go backend already uses 8080.
Stop the cluster with `minikube stop` when it is not needed, or remove it with
`minikube delete`.

Docker-in-Docker requires a privileged development container; only run trusted
code in it. This configuration is for development, not production deployment.

### Extending the environment

Add reusable tools under `features` instead of maintaining a custom image until
one is needed. Toolchains currently track latest Go and Node.js LTS because the
application versions are not yet defined; pin compatible versions here when
`go.mod` and frontend manifests are introduced. Also align kubectl with the
target cluster version when one is selected.

After configuration changes, run **Codespaces: Rebuild Container** (or
**Dev Containers: Rebuild Container** locally).
