import ColoradoLaw.Cases

namespace ColoradoLaw.PublicProceedings

/- § 13-1-132(3.5). Supply case-specific findings and procedural facts.
   The input for a less restrictive alternative includes audio-only coverage.
   A substantial technology or staffing limitation is distinct from a
   temporary internet or technology problem in the amended statute. -/
structure Hearing where
  openCriminal : Bool := true
  excludedJuvenileStage : Bool := false
  inCustodyMunicipalIncarcerationPossible : Bool := false
  insufficientCapability : Bool := false
  lackedOnSep1_2023AndGracePeriodStillApplies : Bool := false
  staffingProblem : Bool := false
  temporaryInterruption : Bool := false
  courtClosedToPublic : Bool := false
  onRecordCaseRiskFinding : Bool := false
  onRecordNoLessRestrictiveFinding : Bool := false
  deriving Repr

def needsObservation (h : Hearing) :=
  h.openCriminal && !h.excludedJuvenileStage && !h.courtClosedToPublic &&
    !h.temporaryInterruption && !h.lackedOnSep1_2023AndGracePeriodStillApplies &&
    (h.inCustodyMunicipalIncarcerationPossible || !(h.insufficientCapability || h.staffingProblem)) &&
    !(h.onRecordCaseRiskFinding && h.onRecordNoLessRestrictiveFinding)

theorem municipal_duty (h : Hearing) (municipal : h.inCustodyMunicipalIncarcerationPossible = true) :
    needsObservation h = true ↔
    h.openCriminal = true ∧ h.excludedJuvenileStage = false ∧ h.courtClosedToPublic = false ∧
    h.temporaryInterruption = false ∧ h.lackedOnSep1_2023AndGracePeriodStillApplies = false ∧
    (h.onRecordCaseRiskFinding = false ∨ h.onRecordNoLessRestrictiveFinding = false) := by
  simp [needsObservation,municipal,and_assoc]

theorem two_findings_required (risk noAlternative : Bool) :
    needsObservation {onRecordCaseRiskFinding := risk, onRecordNoLessRestrictiveFinding := noAlternative} =
      !(risk && noAlternative) := rfl

theorem juvenile_exception (h : Hearing) (excluded : h.excludedJuvenileStage = true) :
    needsObservation h = false := by simp [needsObservation,excluded]

/-- Jurisdiction and dates for CJD 26-02. The end is the actual adjournment,
    subject to rescission or replacement. It is supplied rather than guessed. -/
def extendedPause (stateTrial : Bool) (effective ends date : Nat) :=
  stateTrial && decide (effective ≤ date ∧ date < ends)

theorem pause_outside_municipal (a b d : Nat) : extendedPause false a b d = false := rfl

theorem pause_ends (state : Bool) (a b : Nat) : extendedPause state a b b = false := by
  simp [extendedPause]

/-- When neither a judge nor the law authorizes a recording, the notice and
    recording rules apply independently of the duty to offer observation. -/
def recordingAllowed (expressPermission : Bool) := expressPermission

private def t13 := "https://olls.info/crs/crs2026-title-13.pdf"
private def cjd := "https://www.coloradojudicial.gov/sites/default/files/2026-12/CJD%2026-02%20Effective%20Dec%2015%202026%20WEB%20A11Y.pdf"
private def directive : Source := ⟨"Colorado Supreme Court Chief Justice","CJD 26-02, pp. 4–5",cjd,
  "The directive pauses the statewide presumption in state trial courts. Judicial officers may continue streaming. It preserves public access in the physical courtroom and recognizes discretionary remote access."⟩
private def statute : Source := ⟨"Colorado General Assembly","C.R.S. § 13-1-132(3.5)(a), (g), (h)",t13,
  "Open criminal proceedings in all Colorado courts must be remotely accessible unless a listed exception applies. The individualized exception requires case-specific findings of risk and the absence of less restrictive alternatives."⟩
private def precedence : List Source := [
  ⟨"Colorado General Assembly","C.R.S. § 13-1-132(4)",t13,
    "The statute states that it supersedes directives limiting remote access and that implementing court rules must not narrow or conflict with its requirements."⟩,
  ⟨"Colorado","Colo. Const. arts. III and VI, §§ 1, 2, 5(2), 21","https://olls.info/crs/crs2026-title-00.pdf",
    "The directive cites separation of powers and the judiciary’s constitutional authority over administration and procedure."⟩]

def pause : Comparison where
  id := "court-pause"
  title := "State trial courts · December livestreaming pause"
  period := "CJD effective December 15, 2026 · statute effective April 27, 2026"
  jurisdictionIds := ["08"]
  higher := ⟨statute,"withhold live remote observation of this hearing",
    if needsObservation {} then .prohibits else .exemption,
    ⟨["open adult criminal hearing","no statutory exception applies"],[]⟩⟩
  lower := ⟨directive,"withhold live remote observation of this hearing",.protectedPermission,
    ⟨["the new directive applies at the hearing date","Colorado state trial court",
       "the pause is treated as independent authority to withhold observation in this case"],[]⟩⟩
  scenario := ⟨["open adult criminal hearing","no statutory exception applies",
    "the new directive applies at the hearing date","Colorado state trial court"],[]⟩
  supportingSources := precedence
  explanation := "If the statewide pause supplies independent authority to withhold public remote observation in an ordinary covered case, it clashes with the statutory requirement. A court remains free under the directive to stream, and the statute recognizes case-specific exceptions. The directive invokes constitutional authority. The formal comparison leaves the effect of that claim open."

def municipal : Comparison :=
  { pause with
    id := "court-pause-municipal"
    title := "Municipal court · livestreaming scope"
    scenario := ⟨["open adult criminal hearing","no statutory exception applies"],["Colorado state trial court"]⟩
    explanation := "This directive covers state trial courts. A municipal court remains within the statutory comparison unless another exception applies. The statutory custody rule also limits use of the capability and staffing exceptions." }

def safeguards : Comparison where
  id := "court-pause-recording"
  title := "Livestreams · authorization to record"
  period := "CJD 26-02 and 2026 C.R.S."
  jurisdictionIds := ["08"]
  higher := ⟨⟨"Colorado General Assembly","C.R.S. § 13-1-132(3.5)(c)",t13,
    "Courts must take reasonable steps to prevent recording without permission, including an on-screen warning."⟩,
    "allow the public to record this livestream without court permission",
    if recordingAllowed false then .exemption else .prohibits,⟨["streaming covered proceeding","no court permission"],[]⟩⟩
  lower := ⟨⟨"Colorado Supreme Court Chief Justice","CJD 26-02, p. 5",cjd,
    "Recording of a streamed proceeding is prohibited unless expressly authorized by the court."⟩,
    "allow the public to record this livestream without court permission",.prohibits,
    ⟨["state trial court under CJD 26-02"],[]⟩⟩
  scenario := ⟨["streaming covered proceeding","no court permission","state trial court under CJD 26-02"],[]⟩
  explanation := "The texts agree that express permission is needed to record. The notice duty and whether to offer a livestream are separate questions."

/- RTD governance. Dates refer to the law's January 2029 transition.
   A higher threshold can satisfy a statutory minimum when both apply. -/
def statutoryVotes (year : Nat) := if year < 2029 then 8 else 5

def approved (year affirmative present total : Nat) :=
  decide (0 < total ∧ affirmative ≤ present ∧ present ≤ total ∧ total < 2*present ∧
    statutoryVotes year ≤ affirmative)

theorem majority_necessary (y a p t : Nat) (ok : approved y a p t = true) :
    t / 2 < p := by
  simp [approved] at ok
  omega

theorem january_transition :
    approved 2028 5 5 15 = false ∧ approved 2029 5 5 9 = true := by decide

def closeLocal (qualifiedTopic cited identified formalMeeting : Bool) (yes present : Nat) :=
  qualifiedTopic && cited && identified && formalMeeting &&
    decide (0 < present ∧ yes ≤ present ∧ 2*present ≤ 3*yes)

theorem threshold_exact (yes total : Nat) (pos : total > 0) (bounded : yes ≤ total) :
    closeLocal true true true true yes total = true ↔ (2*total+2)/3 ≤ yes := by
  simp [closeLocal,pos,bounded]
  omega

theorem ten_all_fifteen : closeLocal true true true true 10 15 = true := by decide

theorem ten_impossible_nine (yes present : Nat) (valid : yes ≤ present) (small : present ≤ 9) :
    ¬ 10 ≤ yes := by omega

private def t24 := "https://olls.info/crs/crs2026-title-24.pdf"
private def t32 := "https://olls.info/crs/crs2026-title-32.pdf"
private def rtdLaw : Source := ⟨"Colorado","C.R.S. §§ 32-9-111, 32-9-111.5 and 32-9-116",t32,
  "The nine-seat structure starts January 1, 2029. A majority constitutes a quorum. An action needs eight affirmative votes before 2029 and five thereafter."⟩
private def rtdUrl := "https://cdn.rtd-denver.com/image/upload/v1746802355/Amended_Bylaws_as_of_04-2025_yijo5k.pdf"
private def rtd := "Regional Transportation District"
private def mayClose : Source := ⟨"Colorado","C.R.S. § 24-6-402(4)",t24,
  "A local body may go into executive session on a listed topic only with the required announcement and a two-thirds affirmative vote of the quorum present at a regular or special meeting."⟩
private def closeBylaw : Source := ⟨rtd,"Bylaws art. IV, § 6(b)",rtdUrl,
  "The board requires ten affirmative votes to enter executive session and incorporates the Open Meetings Law."⟩

private def districtCompare (id title period : String) (state instrument : Source) (subject : String)
    (hi lo : Effect) (facts extra : List String) (why : String) : Comparison :=
  { id := "rtd-governance-" ++ id, title, period, jurisdictionIds := ["08","special-64116"]
    higher := ⟨state,subject,hi,⟨facts,[]⟩⟩
    lower := ⟨instrument,subject,lo,⟨extra,[]⟩⟩
    scenario := ⟨facts,[]⟩
    explanation := why }

def closing := districtCompare "closed" "RTD · ten votes to close a meeting"
  "2025 bylaws and 2026 law" mayClose closeBylaw
  "convene the executive session after a ten-to-five vote"
  (if closeLocal true true true true 10 15 then .exemption else .prohibits) .exemption
  ["all 15 directors present","10 vote for closure","lawful topic at regular meeting",
   "particular topic and legal basis announced publicly"] []
  "Ten out of fifteen meets both numerical thresholds. The statutes still constrain the topic, announcement and actions in the closed session."

def current := districtCompare "votes" "RTD · eight votes for board action"
  "Before January 1, 2029" rtdLaw
  ⟨rtd,"Bylaws art. V, §§ 1–2",rtdUrl,
    "Eight directors make a quorum for regular and special board meetings. Generally eight affirmative votes are needed for action, subject to law and bylaw exceptions."⟩
  "take the board action supported by eight directors"
  (if approved 2028 8 8 15 then .exemption else .prohibits) .exemption
  ["eight valid affirmative votes","15 board seats and eight members present","regular open meeting in the district"] []
  "The quorum and voting thresholds agree for this meeting under the law in force before 2029. Other procedural conditions may apply."

def transition := districtCompare "transition" "RTD · board action after the 2029 transition"
  "Future statutory change · bylaw implementation unresolved" rtdLaw
  ⟨rtd,"Bylaws art. V, §§ 1–2",rtdUrl,
    "The old text specifies eight for quorum and generally eight affirmative votes, including an exception where law requires otherwise."⟩
  "take a five-vote action with five members present"
  .stateObjective .prohibits
  ["January 2029 or later","nine-seat board","five members attend and vote for action"]
  ["the old attendance and vote thresholds are still applied to this action"]
  "Five meets the new statutory quorum and voting thresholds. Preserving eight would change what the board can do. The old bylaws refer to requirements of law. The remaining question is which bylaws govern and whether a higher threshold can apply."

def notice := districtCompare "notice" "RTD · public notice and director notice"
  "2025 bylaws and 2026 law"
  ⟨"Colorado","C.R.S. § 24-6-402(2)(c)(I)–(III)",t24,
    "Certain meetings need full, timely public notice. There are safe harbors under specified conditions for a designated public place or a qualifying website."⟩
  ⟨rtd,"Bylaws art. IV, §§ 7(c), 9",rtdUrl,
    "The bylaws require public posting at least 24 hours before meetings and separately allow directors to waive their own notice."⟩
  "give qualifying public notice at least 24 hours before this meeting" .requires .requires
  ["regular meeting with action and quorum","qualifying physical posting with available agenda",
   "all directors waived their own notices"] []
  "The waiver concerns notice to directors. It leaves the separate public notice condition in place."

def checks := [pause,municipal,safeguards,closing,current,transition,notice]

theorem outcomes : checks.map Comparison.finding =
    [.needsReview,.disjoint,.compatibleInScenario,.compatibleInScenario,.compatibleInScenario,
     .needsReview,.compatibleInScenario] := by decide

end ColoradoLaw.PublicProceedings
