import ColoradoLaw.Completion

open Lean ColoradoLaw

private def sourceJson (source : Source) : Json :=
  Json.mkObj [
    ("authority", toJson source.authority), ("citation", toJson source.citation),
    ("url", toJson source.url), ("reading", toJson source.reading)
  ]

private def findingKey : Finding → String
  | .directContradiction => "direct"
  | .operationalConflict => "operational"
  | .regulatoryGap => "gap"
  | .compatibleInScenario => "compatible"
  | .disjoint => "disjoint"
  | .needsReview => "review"

private def effectLabel : Effect → String
  | .requires => "Requirement"
  | .prohibits => "Prohibition"
  | .protectedPermission => "Protected permission"
  | .exemption => "Exception or allowance"
  | .stateObjective => "State regulatory objective"
  | .wageFloor cents => s!"Minimum wage ({cents} cents/hour)"

private def comparisonJson (comparison : Comparison) : Json :=
  let review := comparison.finding == .needsReview
  Json.mkObj [
    ("openFacts",toJson (if review then comparison.openFacts else [])),
    ("resolutions",toJson (if review then comparison.reviews.map findingKey else [])),
    ("id", toJson comparison.id), ("title", toJson comparison.title),
    ("finding", toJson (findingKey comparison.finding)),
    ("period", toJson comparison.period), ("jurisdictions", toJson comparison.jurisdictionIds),
    ("higher", sourceJson comparison.higher.source), ("higherEffect", toJson (effectLabel comparison.higher.effect)),
    ("local", sourceJson comparison.lower.source), ("localEffect", toJson (effectLabel comparison.lower.effect)),
    ("present", toJson comparison.scenario.present), ("absent", toJson comparison.scenario.absent),
    ("explanation", toJson comparison.explanation),
    ("holding", (comparison.holding.map (fun holding => sourceJson holding.source)).getD Json.null),
    ("support", toJson ((comparison.minimumStringency.toList ++ comparison.supportingSources).map sourceJson)),
    ("scopeOverlap", toJson (scopesOverlap comparison.higher.scope comparison.lower.scope))
  ]

def main : IO Unit :=
  IO.println (toJson (ColoradoLaw.publishedComparisons.map comparisonJson)).compress
