#! /bin/bash

source `dirname $0`/lib/functions.sh

cmd "Let's try Kyverno" "kyverno version"

showcode "Let's look at our input data" json "./1-data/office-cooling.json"
showcode "And now our Kyverno policy" yaml "./2-policies/kyverno/office-cooling.yaml"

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

cmd "I pre-deployed \"Policy Reporter (UI)\"" "kubectl get all -n policy-reporter"

# TODO

cmd "Look at what we just pushed" "kubectl get clusterreports"

showcode "Simple JQ fields mapping (should be built in?)" json "./3-results/kyverno-json-to-openpolicy.json"

cmd "Convert our Kyverno output to OpenReports" "jq -f ./3-results/kyverno-json-to-openpolicy.json < $KYVERNO_RESULT_FILE"

comment "The END :)"
