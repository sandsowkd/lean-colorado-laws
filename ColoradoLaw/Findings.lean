import ColoradoLaw.Completion

namespace ColoradoLaw

/-- Characterization for the actual classifier used in the register, including
    its independent check for a local exemption below a state minimum. -/
theorem Comparison.direct_iff (c : Comparison) :
    c.finding = .directContradiction ↔
      c.higher.scope.check c.scenario = .applies ∧
      c.lower.scope.check c.scenario = .applies ∧
      c.higher.subject = c.lower.subject ∧
      DirectClash c.higher.effect c.lower.effect := by
  constructor
  · intro h
    unfold Comparison.finding at h
    split at h
    · contradiction
    · exact directRequiresOverlapClash _ _ _ _ h
  · rintro ⟨a, b, same, clash⟩
    have noGap : c.hasRegulatoryGap ≠ true := by
      intro gap
      obtain ⟨_, _, hi, lo, _, _⟩ := c.hasRegulatoryGap_iff.mp gap
      simp [DirectClash, hi, lo] at clash
    simp [Comparison.finding, noGap, assess, a, b, same, (directClash_correct _ _).mpr clash]

/-- Separate judicial holdings and the two older Green Valley Ranch texts
    from the conditional comparisons of published rules. -/
def Comparison.conditional (c : Comparison) : Bool :=
  c.holding.isNone && c.id != "gvr-old-gardens" && c.id != "gvr-old-signs" && c.finding == .directContradiction

def conditionalComparisons : List Comparison :=
  publishedComparisons.filter Comparison.conditional

theorem conditional_sound (c : Comparison) (selected : c ∈ conditionalComparisons) :
    c.higher.scope.check c.scenario = .applies ∧
    c.lower.scope.check c.scenario = .applies ∧
    c.higher.subject = c.lower.subject ∧
    DirectClash c.higher.effect c.lower.effect := by
  have check := (List.mem_filter.mp selected).2
  exact c.direct_iff.mp (by simpa using (Bool.and_eq_true _ _).mp check |>.2)

set_option maxHeartbeats 4000000 in
set_option maxRecDepth 8000 in
/-- Pin the whole result, including any additions or omissions, to the checked
    readings in this snapshot. These IDs are the output of the classifier. -/
theorem conditional_ids :
    conditionalComparisons.map Comparison.id =
      ["johnstown-occupancy", "wiggins-occupancy", "northglenn-occupancy",
       "collections-castle-interest", "collections-castle-payment", "collections-woodmoor-daily",
       "collections-woodmoor-cap", "collections-woodmoor-foreclosure", "vail-split",
       "adu-northglenn", "adu-joint", "school-records-poudre", "hoa-meetings-woodmoor-special"] := by
  decide +kernel

theorem conditional_count : conditionalComparisons.length = 13 := by
  simpa using congrArg List.length conditional_ids

end ColoradoLaw
