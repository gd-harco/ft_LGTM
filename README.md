# ft_LGTM
A Code Playgound to Wasm application, with a full observability stack following the LGTM principle

```mermaid
flowchart TD
    U[Utilisateur]
    GH[GitHub]

    subgraph K8S["Cluster Kubernetes (Kind)"]

        subgraph NS_GW["ns: gateway"]
            ING["Traefik (Gateway API)"]
        end

        subgraph NS_APP["ns: app"]
            FRONT[Frontend]
            API[API]
            IPFS[("IPFS (Kubo)")]
        end

        subgraph NS_SANDBOX["ns: sandbox - zone non fiable"]
            COMP[Compilateur]
            WASM[Runner WASI]
        end

        subgraph NS_OBS["ns: observability - Stack LGTM"]
            OTEL[OTel Collector]
            LOKI[Loki]
            TEMPO[Tempo]
            MIMIR[Mimir]
            GRAF[Grafana]
        end

        subgraph NS_ARGO["ns: argocd - Continuous Deployment"]
            ARGO[Argo CD]
        end
    end

    U -->|HTTP| ING
    ING -->|lgtm.ft-server.fr| FRONT
    ING -->|/api| API
    ING -->|grafana.lgtm.ft-server.fr| GRAF
    ING -->|argocd.lgtm.ft-server.fr| ARGO

    ARGO -.->|PULL| GH
    ARGO -->|DEPLOY| NS_GW & NS_APP & NS_SANDBOX & NS_OBS
    API -->|".go"| COMP
    COMP -->|".wasm"| API
    API -->|".wasm"| WASM
    WASM -->|"stdout"| API
    API -->|"dossier complet"| IPFS

    API & COMP & WASM -.->|OTLP| OTEL
    OTEL -.-> LOKI & TEMPO & MIMIR
    GRAF -.-> LOKI & TEMPO & MIMIR

    subgraph LEGEND["Légende"]
        L1[Fait]
        L2[En cours]
        L3[À faire]
    end

    classDef done fill:#d1fae5,stroke:#059669,color:#064e3b
    classDef wip fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef todo fill:#f3f4f6,stroke:#6b7280,stroke-dasharray:5 5,color:#374151

    class L1 done
    class L2 wip
    class L3,FRONT,API,IPFS,COMP,WASM,ING,ARGO,OTEL,LOKI,TEMPO,MIMIR,GRAF todo

    style NS_SANDBOX fill:#fee2e2,stroke:#dc2626,stroke-width:2px,stroke-dasharray:6 3
```