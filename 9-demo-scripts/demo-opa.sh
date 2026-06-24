#! /bin/bash

source `dirname $0`/lib/functions.sh

simple_comment "Here we (Re)go"

showcode "Same input data" json "./1-data/office-cooling.json"
showcode "Same policy (but different)" yaml "./2-policies/opa/office_cooling.rego"

cmd "Show overall status" "opa eval --format=pretty
  -d 2-policies/opa/office_cooling.rego \
  -i 1-data/office-cooling.json \
  'data' | jq"
