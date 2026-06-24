# METADATA
# title: Office Cooling Policy
# description: "Ensures office AC settings follow eco-responsible guidelines during heatwaves. Source: ADEME recommendations for tertiary buildings. Each degree lower costs ~7% more energy."
# entrypoint: true

package office.cooling

import future.keywords.if
import future.keywords.in
import future.keywords.contains

# excepted(resource, rule) if {
# 	exc := data.exceptions[_]
# 	exc.resource == resource
# 	rule in exc.rules
# }

violation contains v if {
	room := input[_]
	room.current_ac_target_temperature_in_celsius < 26
	v := {
		"rule":     "ac-minimum-temperature",
		"resource": room.name,
		"severity": "MEDIUM",
		"message":  sprintf("AC set to %v°C — must be >= 26°C", [room.current_ac_target_temperature_in_celsius]),
	}
}

violation contains v if {
	room := input[_]
	delta := room.current_external_temperature_in_celsius - room.current_ac_target_temperature_in_celsius
	delta > 7
	v := {
		"rule":     "ac-delta-from-outside",
		"resource": room.name,
		"severity": "HIGH",
		"message":  sprintf("Delta outside/AC is %v°C (max 7°C)", [delta]),
	}
}

compliant if {
	count(violation) == 0
}

_all_rules := {"ac-minimum-temperature", "ac-delta-from-outside"}

summary[rule] := counts if {
	rule := _all_rules[_]
	failing := {v.resource | violation[v]; v.rule == rule}
	counts := {"pass": count(input) - count(failing), "fail": count(failing)}
}
