# ft_LGTM
A Code Playgound to Wasm application, with a full observability stack following the LGTM principle

```mermaid
flowchart TD
    U[Utilisateur]

    subgraph K8S["Kubernetes"]
        ING[Ingress]
        FRONT[Frontend]

        subgraph BACK["Webserver Backend"]
            API[API]
            COMP[Compilateur]
            WASM[Runner WASI]
        end

        IPFS[("IPFS (Kubo)")]

        subgraph OBS["Stack LGTM"]
            OTEL[OTel Collector]
            LOKI[Loki]
            TEMPO[Tempo]
            MIMIR[Mimir]
            GRAF[Grafana]
        end
    end

    U -->|HTTP| ING
    ING --> FRONT
    ING -->|"/api"| API
    API -->|".go"| COMP
    COMP -->|".wasm"| API
    API -->|".wasm"| WASM
    WASM -->|"stdout"| API
    API -->|"dossier complet"| IPFS

    API & COMP & WASM -.->|OTLP| OTEL
    OTEL -.-> LOKI & TEMPO & MIMIR
    GRAF -.-> LOKI & TEMPO & MIMIR
```