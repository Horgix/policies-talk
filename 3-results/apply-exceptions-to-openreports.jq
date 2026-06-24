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
