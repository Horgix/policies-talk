#! /bin/bash

source `dirname $0`/lib/functions.sh

simple_comment "We're just looking at inputs for now"

cmd "Let's try Kyverno" "kyverno version"

showcode "Let's look at our input data" json "./1-data/office-cooling.json"
showcode "And now our Kyverno policy" yaml "./2-policies/kyverno/office-cooling.yaml"

simple_comment "Apply Kyverno for the first time"

cmd "Let's check our AC settings" "kyverno json scan \
    --payload 1-data/office-cooling.json \
    --policy 2-policies/kyverno/office-cooling.yaml"

cmd "Looking at failures only" "kyverno json scan \
    --payload 1-data/office-cooling.json \
    --policy 2-policies/kyverno/office-cooling.yaml | grep FAILED"

cmd "Looking at success only" "kyverno json scan \
    --payload 1-data/office-cooling.json \
    --policy 2-policies/kyverno/office-cooling.yaml | grep PASSED"


KYVERNO_RESULT_FILE=./3-results/kyverno_office-cooling_results.json

cmd "Let's store the output for further use" "kyverno json scan \
    --payload 1-data/office-cooling.json \
    --policy 2-policies/kyverno/office-cooling.yaml \
    --output json > $KYVERNO_RESULT_FILE"

simple_comment "Moving to OpenReports (result schema) & PolicyReporter (UI)"

cmd "I pre-deployed \"Policy Reporter (UI)\"" "kubectl get all -n policy-reporter"

cmd "... and the CRDs (think: schema) for OpenReports" "kubectl api-resources --api-group=openreports.io"

showcode "Simple JQ fields mapping (should be built in?)" json "./3-results/kyverno-json-to-openreports.jq"

KYVERNO_RESULT_FILE_OPENREPORTS=./3-results/kyverno_office-cooling_results_openreports.json
cmd "Convert our Kyverno output to OpenReports" "jq -f ./3-results/kyverno-json-to-openreports.jq < $KYVERNO_RESULT_FILE > $KYVERNO_RESULT_FILE_OPENREPORTS"

cmd "Feed it in" "kubectl apply -f $KYVERNO_RESULT_FILE_OPENREPORTS"

cmd "Look at what we just pushed" "kubectl get clusterreports"

simple_comment "Exceptions? Who said exceptions?"

showcode "What about consciously ignoring some failures?" yaml "4-exceptions/office-cooling.yaml"

KYVERNO_SKIPS_INTERMEDIATE_FILE=./3-results/kyverno_office-cooling_results_skips.json

cmd "Mapping our skips to something usable" "yq -o json 4-exceptions/office-cooling.yaml \
| jq '.exceptions[] | .resource as \$r | .rules[] | \"\\(\$r)/\\(.)\"' \
  > $KYVERNO_SKIPS_INTERMEDIATE_FILE"

showcode "Again some jq wizardry" json "3-results/apply-exceptions-to-openreports.jq"

KYVERNO_RESULT_FILE_OPENREPORTS_WITH_SKIPS=./3-results/kyverno_office-cooling_results_openreports-with-skips.json

cmd "Applying exceptions to ClusterReport" "jq --slurpfile skip $KYVERNO_SKIPS_INTERMEDIATE_FILE -f 3-results/apply-exceptions-to-openreports.jq $KYVERNO_RESULT_FILE_OPENREPORTS > $KYVERNO_RESULT_FILE_OPENREPORTS_WITH_SKIPS"

cmd "Feed it in again" "kubectl apply -f $KYVERNO_RESULT_FILE_OPENREPORTS_WITH_SKIPS"

cmd "Look (again) at what we just pushed" "kubectl get clusterreports"

comment "The END :)"
