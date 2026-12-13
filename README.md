# IBM ACE CI/CD on AWS: GitHub → Jenkins → Docker → EC2

End-to-end CI/CD proof of concept for an **IBM App Connect Enterprise (ACE) 12** application.
A `git push` from the ACE Toolkit automatically compiles the BAR, builds a Docker image, redeploys the integration server on AWS EC2 and runs a smoke test, with no manual steps.

## Architecture

```mermaid
flowchart LR
    Dev["Developer<br/>ACE Toolkit"] -- git push --> GH["GitHub<br/>ace-cicd-poc"]
    GH -- "webhook (HTTP POST)" --> J

    subgraph EC2["AWS EC2 (Ubuntu, Elastic IP)"]
        J["Jenkins<br/>declarative pipeline"]
        J --> S1["1. Checkout"]
        S1 --> S2["2. docker build<br/>ibmint package → BAR<br/>ibmint deploy"]
        S2 --> S3["3. Archive BAR artifact"]
        S3 --> S4["4. Deploy container<br/>(tag = build number)"]
        S4 --> S5["5. Smoke test"]
        S4 --> C["Docker container<br/>ACE 12 IntegrationServer<br/>:7800 HTTP · :7600 admin"]
    end

    User["Client / curl"] -- "POST /ace_cicd_service" --> C
```

```
Developer (ACE Toolkit) ── git push ──► GitHub repo
                                          │ webhook (HTTP POST)
                                          ▼
                      AWS EC2 (Ubuntu, Elastic IP) ─ Jenkins pipeline
                        1. Checkout code
                        2. docker build → ibmint package (BAR) + ibmint deploy
                        3. Archive BAR as build artifact
                        4. Replace running container (tagged by build number)
                        5. Smoke test the HTTP endpoint
                                          ▼
                      Docker container: ACE 12 IntegrationServer
                        :7800 /ace_cicd_service   :7600 admin UI
```

## Tech stack

IBM ACE 12 (ESQL, `ibmint`) · Git & GitHub (webhooks) · Jenkins (declarative Jenkinsfile) · Docker · AWS EC2 (security groups, Elastic IP) · Ubuntu Linux

## Repository layout

| Path | Purpose |
|---|---|
| `ace_cicd_poc/` | ACE Toolkit application: HTTP Input → Compute (ESQL) → HTTP Reply passthrough flow |
| `base-image/Dockerfile` | Reusable **ACE runtime base image** (`ace-base:12`): Ubuntu + ACE 12, non-root `aceuser`, empty server work directory. Built once. |
| `Dockerfile` | **App image**: compiles the project into a BAR with `ibmint package`, deploys it with `ibmint deploy`, starts `IntegrationServer` |
| `Jenkinsfile` | CI/CD pipeline: Checkout → Build image → Archive BAR → Deploy → Smoke test |
| `.dockerignore` / `.gitignore` | Keep the build context small; never commit the ACE installer or BAR files |

## Pipeline stages

1. **Checkout**: Jenkins pulls the commit that triggered the webhook.
2. **Build image (compile BAR)**: `docker build` runs `ibmint package` + `ibmint deploy` on top of `ace-base:12`.
3. **Archive BAR**: the compiled `ace_cicd_poc.bar` is extracted and stored as a Jenkins build artifact.
4. **Deploy**: the previous container is replaced by the new image, tagged with the Jenkins build number (easy rollback), with `--restart unless-stopped`.
5. **Smoke test**: the pipeline calls `/ace_cicd_service` until it responds, and fails the build (printing ACE logs) if it doesn't.

## Design decisions

- **Layered images**: the heavy ACE runtime lives in a base image built once, so each pipeline run only rebuilds the small app layer.
- **BAR built in the pipeline** with `ibmint` instead of exporting from the Toolkit by hand, so builds are repeatable.
- **Non-root container user** (`aceuser`).
- **Least-privilege security group**: SSH and the ACE admin port are restricted to the admin IP; only Jenkins (webhook) and the service port are public.
- **Pipeline as code**: the Jenkinsfile is versioned with the application.

## Try it

```bash
curl -X POST -H "Content-Type: application/json" \
     -d '{"hello":"ace"}' \
     http://<server-ip>:7800/ace_cicd_service
# <Output>Hi This is a sample message</Output>
```

## Notes

- The ACE Linux installer (`ace.tar.gz`) is licensed IBM software and is **not** stored in this repo. Download it separately and build the base image with `docker build -t ace-base:12 base-image/`.
- Possible next steps: Kubernetes (k3s) deployment, pushing images to a registry (Amazon ECR), and parameterising environment config with ACE policies.
