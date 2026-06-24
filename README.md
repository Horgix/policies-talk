# Platform Policies Demo

> Demo material for the BreizhCamp 2026 talk —
> **"Arrêtez le feeling : pilotez vos pratiques avec des policies"**

This repository shows how to use policy engines to evaluate compliance of real
engineering resources — Datadog monitors, GitHub repositories, and AWS RDS
instances — against explicit, versioned rules.

The two engines demonstrated are [Kyverno JSON](https://kyverno.github.io/kyverno-json/) and [OPA/Rego](https://www.openpolicyagent.org/). Same data, same rules, two different approaches.

## Reproducing

### Requirements

- A Kubernetes cluster (`kind` is nice if you want to run locally!)
- TODO Policy reporter ui
- The `kyverno` CLI - version `1.17.1` was used for this talk

```sh
helm repo add policy-reporter https://kyverno.github.io/policy-reporter 
helm repo update
helm install policy-reporter policy-reporter/policy-reporter --create-namespace -n policy-reporter --values policy-report-values.yaml
# Access the UI
kubectl port-forward service/policy-reporter-ui 8080:8080 -n policy-reporter
```
