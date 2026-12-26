//
//  RuleOptionSummary.swift
//  SwiftFormatRuleStudio
//

import SwiftFormatRuleStudioCore

/// `--flag = value` lines for the options that tune `ruleID` — the value being
/// the active config's override or SwiftFormat's default. Empty when the rule has
/// no options. Shared by the Preview tab's triggered-rules list and the Impact
/// tab's rule rows so both describe a rule's knobs identically.
@MainActor
func ruleOptionLines(forRule ruleID: String, catalog: RuleStudioModel, config: ConfigModel) -> [String] {
    catalog.options.tuning(rule: ruleID).map { option in
        if let value = config.config.options[option.key] {
            return "\(option.name) = \(value)"
        }
        if let defaultValue = option.defaultValue {
            return "\(option.name) = \(defaultValue)"
        }
        return option.name
    }
}
