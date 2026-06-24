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

## Example run

```sh
$ bash 9-demo-scripts/demo-kyverno.sh

# We're just looking at inputs for now

# Let's try Kyverno
$ kyverno version
Version: 1.17.1
Time: 2026-02-19T10:55:49Z
Git commit ID: 0fe91382401630df2c26c5525dd9eb9c0df1b0ef
Done

# Let's look at our input data
$ ./1-data/office-cooling.json
[
  {
    "name": "openspace-engineering",
    "current_ac_target_temperature_in_celsius": 26,
    "current_external_temperature_in_celsius": 34,
    "external_temperature_source": "Météo France — Rennes"
  },
  {
    "name": "openspace-marketing",
    "current_ac_target_temperature_in_celsius": 20,
    "current_external_temperature_in_celsius": 43,
    "external_temperature_source": "Météo France — Rennes"
  },
  {
    "name": "meeting-room-orga-breizhcamp",
    "current_ac_target_temperature_in_celsius": 36,
    "current_external_temperature_in_celsius": 43,
    "external_temperature_source": "Météo France — Rennes"
  },
  {
    "name": "server-room",
    "current_ac_target_temperature_in_celsius": 19,
    "current_external_temperature_in_celsius": 43,
    "external_temperature_source": "Météo France — Rennes"
  }
]

# And now our Kyverno policy
$ ./2-policies/kyverno/office-cooling.yaml
apiVersion: json.kyverno.io/v1alpha1
kind: ValidatingPolicy
metadata:
  name: office-cooling
  annotations:
    description: >
      Ensures office AC settings follow eco-responsible guidelines during heatwaves.
      Source: ADEME recommendations for tertiary buildings. Each degree lower costs ~7% more energy.
spec:
  rules:
    - name: ac-minimum-temperature
      identifier: name
      assert:
        all:
          - message: "AC target must be >= 26°C"
            check:
              (current_ac_target_temperature_in_celsius > `25`): true
    - name: ac-delta-from-outside
      identifier: name
      assert:
        all:
          - message: "Gap between outside temp and AC target must not exceed 7°C"
            check:
              (current_external_temperature_in_celsius - current_ac_target_temperature_in_celsius > `7`): false

# Apply Kyverno for the first time

# Let's check our AC settings
$ kyverno json scan     --payload 1-data/office-cooling.json     --policy 2-policies/kyverno/office-cooling.yaml
Loading policies ...
Loading payload ...
Pre processing ...
Running ( evaluating 4 resources against 1 policy ) ...
- office-cooling / ac-minimum-temperature / openspace-engineering PASSED
- office-cooling / ac-delta-from-outside / openspace-engineering FAILED: -> Gap between outside temp and AC target must not exceed 7°C
 -> all[0].check.(current_external_temperature_in_celsius - current_ac_target_temperature_in_celsius > `7`): Invalid value: true: Expected value: false
- office-cooling / ac-minimum-temperature / openspace-marketing FAILED: -> AC target must be >= 26°C
 -> all[0].check.(current_ac_target_temperature_in_celsius > `25`): Invalid value: false: Expected value: true
- office-cooling / ac-delta-from-outside / openspace-marketing FAILED: -> Gap between outside temp and AC target must not exceed 7°C
 -> all[0].check.(current_external_temperature_in_celsius - current_ac_target_temperature_in_celsius > `7`): Invalid value: true: Expected value: false
- office-cooling / ac-minimum-temperature / meeting-room-orga-breizhcamp PASSED
- office-cooling / ac-delta-from-outside / meeting-room-orga-breizhcamp PASSED
- office-cooling / ac-minimum-temperature / server-room FAILED: -> AC target must be >= 26°C
 -> all[0].check.(current_ac_target_temperature_in_celsius > `25`): Invalid value: false: Expected value: true
- office-cooling / ac-delta-from-outside / server-room FAILED: -> Gap between outside temp and AC target must not exceed 7°C
 -> all[0].check.(current_external_temperature_in_celsius - current_ac_target_temperature_in_celsius > `7`): Invalid value: true: Expected value: false
Done
Done

# Looking at failures only
$ kyverno json scan     --payload 1-data/office-cooling.json     --policy 2-policies/kyverno/office-cooling.yaml | grep FAILED
- office-cooling / ac-delta-from-outside / openspace-engineering FAILED: -> Gap between outside temp and AC target must not exceed 7°C
- office-cooling / ac-minimum-temperature / openspace-marketing FAILED: -> AC target must be >= 26°C
- office-cooling / ac-delta-from-outside / openspace-marketing FAILED: -> Gap between outside temp and AC target must not exceed 7°C
- office-cooling / ac-minimum-temperature / server-room FAILED: -> AC target must be >= 26°C
- office-cooling / ac-delta-from-outside / server-room FAILED: -> Gap between outside temp and AC target must not exceed 7°C
Done

# Looking at success only
$ kyverno json scan     --payload 1-data/office-cooling.json     --policy 2-policies/kyverno/office-cooling.yaml | grep PASSED
- office-cooling / ac-minimum-temperature / openspace-engineering PASSED
- office-cooling / ac-minimum-temperature / meeting-room-orga-breizhcamp PASSED
- office-cooling / ac-delta-from-outside / meeting-room-orga-breizhcamp PASSED
Done

# Let's store the output for further use
$ kyverno json scan     --payload 1-data/office-cooling.json     --policy 2-policies/kyverno/office-cooling.yaml     --output json > ./3-results/kyverno_office-cooling_results.json
Done

# Moving to OpenReports (result schema) & PolicyReporter (UI)

# I pre-deployed "Policy Reporter (UI)"
$ kubectl get all -n policy-reporter
NAME                                      READY   STATUS    RESTARTS       AGE
pod/policy-reporter-865fd9c78-dc427       1/1     Running   5 (168m ago)   20d
pod/policy-reporter-ui-7b744f7894-8h475   1/1     Running   6 (168m ago)   20d

NAME                         TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)    AGE
service/policy-reporter      ClusterIP   10.96.11.40   <none>        8080/TCP   20d
service/policy-reporter-ui   ClusterIP   10.96.47.81   <none>        8080/TCP   20d

NAME                                 READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/policy-reporter      1/1     1            1           20d
deployment.apps/policy-reporter-ui   1/1     1            1           20d

NAME                                            DESIRED   CURRENT   READY   AGE
replicaset.apps/policy-reporter-865fd9c78       1         1         1       20d
replicaset.apps/policy-reporter-ui-7b744f7894   1         1         1       20d

Done
# ... and the CRDs (think: schema) for OpenReports
$ kubectl api-resources --api-group=openreports.io
NAME             SHORTNAMES   APIVERSION                NAMESPACED   KIND
clusterreports   creps        openreports.io/v1alpha1   false        ClusterReport
reports          reps         openreports.io/v1alpha1   true         Report
Done

# Simple JQ fields mapping (should be built in?)
$ ./3-results/kyverno-json-to-openreports.jq
[.[] |
  .Resource.name as $resource |
  .Policies[] |
  .Policy.metadata.name as $policy |
  .Rules[] |
  {
    policy: $policy,
    rule: .Rule.name,
    result: (if .Violations == null or (.Violations | length) == 0 then "pass" else "fail" end),
    message: (if .Violations != null and (.Violations | length) > 0
              then .Violations[0].Message
              else "All checks passed" end),
    scored: true,
    properties: {resource: $resource},
    timestamp: {seconds: (now | floor), nanos: 0}
  }
] as $results |
{
  apiVersion: "openreports.io/v1alpha1",
  kind: "ClusterReport",
  metadata: {name: "office-cooling"},
  source: "kyverno-json",
  summary: {
    pass: ($results | map(select(.result == "pass")) | length),
    fail: ($results | map(select(.result == "fail")) | length),
    warn: 0, error: 0, skip: 0
  },
  results: $results
}

# Convert our Kyverno output to OpenReports
$ jq -f ./3-results/kyverno-json-to-openreports.jq < ./3-results/kyverno_office-cooling_results.json > ./3-results/kyverno_office-cooling_results_openreports.json
Done

# Feed it in
$ kubectl apply -f ./3-results/kyverno_office-cooling_results_openreports.json
clusterreport.openreports.io/office-cooling configured
Done

# Look at what we just pushed
$ kubectl get clusterreports
NAME             PASS   FAIL   WARN   ERROR   SKIP   AGE
office-cooling   3      5      0      0       0      160m
Done

# Exceptions? Who said exceptions?

# What about consciously ignoring some failures?
$ 4-exceptions/office-cooling.yaml
# Documented policy exceptions
exceptions:
  - policy: office-cooling
    resource: "server-room"
    rules:
      - ac-minimum-temperature
      - ac-delta-from-outside
    reason: >
      Server hardware requires strict thermal control regardless of outside temperature.
      And since AI, we care more about machines & robots than humans apparently anyway.
    approved_by: edouard-the-office-manager
    last_reviewed_on: "2025-02-22"

# Mapping our skips to something usable
$ yq -o json 4-exceptions/office-cooling.yaml | jq '.exceptions[] | .resource as $r | .rules[] | "\($r)/\(.)"'   > ./3-results/kyverno_office-cooling_results_skips.json
Done

# Again some jq wizardry
$ 3-results/apply-exceptions-to-openreports.jq
# Applies exceptions to an openreports.io ClusterReport.
# Matching results are marked as "skip"; summary counters are updated.
#
# Usage:
#   SKIP=$(yq -o json exceptions.yaml | jq '[.exceptions[] | .resource as $r | .rules[] | "\($r)/\(.)"]')
#   jq --argjson skip "$SKIP" -f apply-exceptions.jq cluster-report.json

.results |= map(
  if "\(.properties.resource)/\(.rule)" | IN($skip[])
  then .result = "skip" | .message = "Excepted"
  else .
  end
) |
.summary.skip = (.results | map(select(.result == "skip")) | length) |
.summary.fail = (.results | map(select(.result == "fail")) | length)

# Applying exceptions to ClusterReport
$ jq --slurpfile skip ./3-results/kyverno_office-cooling_results_skips.json -f 3-results/apply-exceptions-to-openreports.jq ./3-results/kyverno_office-cooling_results_openreports.json > ./3-results/kyverno_office-cooling_results_openreports-with-skips.json
Done

# Feed it in again
$ kubectl apply -f ./3-results/kyverno_office-cooling_results_openreports-with-skips.json

clusterreport.openreports.io/office-cooling configured
Done
# Look (again) at what we just pushed
$ kubectl get clusterreports
NAME             PASS   FAIL   WARN   ERROR   SKIP   AGE
office-cooling   3      3      0      0       2      160m
Done

# The END :)
```
