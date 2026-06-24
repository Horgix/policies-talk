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
