# Converts OPA violation output to an openreports.io ClusterReport.
# Requires the original input rooms to reconstruct pass results.
#
# Usage:
#   opa eval -d policy.rego -I input.json "data.office.cooling.violation" --format raw \
#     | jq --argjson rooms "$(cat 1-data/office-cooling.json)" \
#          --argjson rules '["ac-minimum-temperature","ac-delta-from-outside"]' \
#          -f 3-results/opa-to-openreports.jq

. as $violations |

[
  $rooms[] |
  .name as $resource |
  $rules[] as $rule |
  {
    policy:     "office-cooling",
    rule:       $rule,
    result:     (if any($violations[]; .rule == $rule and .resource == $resource) then "fail" else "pass" end),
    message:    ([ $violations[] | select(.rule == $rule and .resource == $resource) | .message ][0] // "All checks passed"),
    scored:     true,
    properties: {resource: $resource}
  }
] as $results |

{
  apiVersion: "openreports.io/v1alpha1",
  kind:       "ClusterReport",
  metadata:   {name: "office-cooling"},
  source:     "opa",
  summary: {
    pass:  ($results | map(select(.result == "pass")) | length),
    fail:  ($results | map(select(.result == "fail")) | length),
    warn:  0, error: 0, skip: 0
  },
  results: $results
}
