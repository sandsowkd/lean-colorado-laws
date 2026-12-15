import ColoradoLaw.Cases

namespace ColoradoLaw.Meetings

/-- C.R.S. § 38-33.3-308(1). Whole days before a unit-owner meeting.
    Delivery method, address, agenda and posting are separate tests. -/
def timelyOwnerNotice (daysBefore : Nat) : Bool := decide (10 ≤ daysBefore ∧ daysBefore ≤ 50)

theorem notice_window (d : Nat) :
    timelyOwnerNotice d = true ↔ 10 ≤ d ∧ d ≤ 50 := by simp [timelyOwnerNotice]

theorem twenty_day_bylaw (d : Nat) :
    (20 ≤ d ∧ timelyOwnerNotice d = true) ↔ 20 ≤ d ∧ d ≤ 50 := by
  rw [notice_window]
  omega

/-- Subsection (2)(b) uses additional email notice. It neither substitutes
    for delivery under subsection (1) nor makes a delay of 24 hours permissible. -/
def needsEmail (hasElectronic requested supplied timeShare : Bool) :=
  hasElectronic && requested && supplied && !timeShare

def emailTiming (special asSoonAsPossible : Bool) (hoursBefore : Nat) :=
  !special || (asSoonAsPossible && decide (24 ≤ hoursBefore))

theorem special_notice (soon : Bool) (hours : Nat) :
    emailTiming true soon hours = true ↔ soon = true ∧ hours ≥ 24 := by
  simp [emailTiming]

/-- Fractions use cross multiplication without rounding. A declared lower
    percentage is expressed in basis points. The total must be positive. -/
def proportion (basisPoints votes total : Nat) :=
  decide (0 < total ∧ votes ≤ total ∧ basisPoints * total ≤ 10000 * votes)

def mayCall (president boardMajority : Bool) (bylawMin : Option Nat) (votes total : Nat) :=
  president || boardMajority ||
    proportion (min 2000 (bylawMin.getD 2000)) votes total

theorem votes_at_twenty (b : Option Nat) (v n : Nat)
    (valid : 0 < n ∧ v ≤ n) (h : 2000*n ≤ 10000*v) :
    mayCall false false b v n = true := by
  simp only [mayCall, Bool.false_or, proportion, decide_eq_true_eq]
  exact ⟨valid.1,valid.2,Nat.le_trans (Nat.mul_le_mul_right _ (Nat.min_le_left _ _)) h⟩

theorem woodmoor_example :
    mayCall false false (some 2500) 20 100 = true ∧ proportion 2500 20 100 = false := by
  decide

/-- § 309(1) applies its default when bylaws supply no different rule.
    The number of owners and the votes eligible to elect the board can differ. -/
def associationQuorum (bylaw : Option Nat) (owners represented eligible : Nat) :=
  proportion (bylaw.getD (if owners > 1000 then 1000 else 2000)) represented eligible

theorem bylaw_quorum (b o r e : Nat) :
    associationQuorum (some b) o r e = proportion b r e := rfl

theorem quorum_boundary :
    associationQuorum none 1000 10 100 = false ∧
    associationQuorum none 1001 10 100 = true := by decide

/-- § 310(1)(b). Count owners present or represented by proxy for the request.
    Other board or delegate votes require a separate applicability determination. -/
def secretRequired (timeShare contestedBoard electedByDelegates communityMatter allOwners quorum boardChoice : Bool)
    (requests represented : Nat) :=
  !timeShare && ((contestedBoard && !electedByDelegates) ||
    (communityMatter && allOwners && quorum && (boardChoice || proportion 2000 requests represented)))

theorem contested_direct (m a q b : Bool) (r n : Nat) :
    secretRequired false true false m a q b r n = true := by simp [secretRequired]

theorem twenty_percent_request (delegates : Bool) (r n : Nat) :
    secretRequired false false delegates true true true false r n =
      proportion 2000 r n := by simp [secretRequired]

/-- § 310(2). Age and earlier expiration are measured at corresponding civil
    dates, in complete months. Separate rules govern the form of appointment. -/
def proxyValid (dated fraudulent revocableWithoutNotice actualRevocation : Bool)
    (earlierExpiry : Option Nat) (elapsedMonths : Nat) :=
  dated && !fraudulent && !revocableWithoutNotice && !actualRevocation &&
    decide (elapsedMonths < min 11 (earlierExpiry.getD 11))

theorem cap_eleven (d f r n : Bool) (expiration : Option Nat) (age : Nat)
    (h : proxyValid d f r n expiration age = true) : age < 11 := by
  simp [proxyValid, Nat.lt_min, and_assoc] at h
  exact h.2.2.2.2.1

theorem extended_dates_still_expire (n m : Nat) (h : 11 ≤ n) :
    proxyValid true false false false (some m) n = false := by
  cases e : proxyValid true false false false (some m) n
  · rfl
  · exact (Nat.not_lt_of_ge h (cap_eleven _ _ _ _ _ _ e)).elim

inductive Topic where
  | personnelOrManager | legalAdvice | misconductInvestigation | protectedProceeding
  | unwarrantedPrivacy | counselCommunication | ordinaryBusiness
  deriving DecidableEq

/-- The caller determines whether a topic meets one of the six statutory
    definitions before classifying it. See § 308(3)–(7). -/
def closedSession (topic : Topic) (announced minutesStateTopic adoptsRule : Bool) :=
  decide (topic ≠ .ordinaryBusiness) && announced && minutesStateTopic && !adoptsRule

theorem no_closed_rule (t : Topic) (a m : Bool) :
    closedSession t a m true = false := by simp [closedSession]

private def title38 := "https://olls.info/crs/crs2026-title-38.pdf"
private def wood := "Woodmoor Improvement Association"
private def woodPdf := "https://woodmoor.org/download/60/governing-documents/15081/wia-bylaws.pdf"
private def gvr := "Green Valley Ranch HOA"
private def gvrPdf := "https://www.gvrhoa.com/_files/ugd/35c3df_f2cd527b564a4bc6857ce3826257ee52.pdf"
private def mcaPdf := "https://www.mca80238.com/s/2024-Policy-Adopting-Procedures-for-The-Conduct-of-Meetings.pdf"
private def castlePdf := "https://thevillagecastlepines.com/wp-content/uploads/2024/05/ConductofMeeting.pdf"
private def coverage := "the cited state provision applies to this community and meeting"
private def applicability : Source := ⟨"Colorado","C.R.S. §§ 38-33.3-115 to -119",title38,
  "Applicability turns on creation date, community type, exemptions and elections. Section 117(1.5) extends specified meeting and proxy provisions to earlier communities for later events."⟩

private def compare (id title period geo : String) (state policy : Source)
    (action : String) (stateEffect policyEffect : Effect) (facts extra : List String) (explanation : String) : Comparison :=
  { id := "hoa-meetings-" ++ id
    title, period, jurisdictionIds := ["08",geo]
    higher := ⟨state,action,stateEffect,⟨coverage :: facts,[]⟩⟩
    lower := ⟨policy,action,policyEffect,⟨extra,[]⟩⟩
    scenario := ⟨coverage :: facts,[]⟩
    supportingSources := [applicability]
    explanation }

private def notice : Source := ⟨"Colorado","C.R.S. § 38-33.3-308(1)",title38,
  "Notice must be hand-delivered or mailed 10 to 50 days before the owners’ meeting, include specified agenda information and be physically posted when feasible."⟩

def specialCall := compare "woodmoor-special" "Woodmoor · owner-called special meeting"
  "Published bylaws read as exclusive · 2026 C.R.S." "08041"
  ⟨"Colorado","C.R.S. § 38-33.3-308(1)",title38,
   "Unit owners with 20% of the votes or a lower bylaw percentage may call a special meeting."⟩
  ⟨wood,"Bylaws art. III, § 2",woodPdf,
   "The bylaws identify a written request from one fourth of voting members as the owner route to a special meeting."⟩
  "allow these owners to call a special meeting"
  (if mayCall false false (some 2500) 20 100 then .protectedPermission else .exemption) .prohibits
  ["100 voting members with one vote each","written request from 20 owners","neither president nor board calls the meeting",
   "the association applies the one-fourth clause as the exclusive owner threshold"]
  ["the association applies the one-fourth clause as the exclusive owner threshold"]
  "The same group has 20% of votes and 20% of members. State law gives this group the right to call the meeting. If the association applies the bylaw as a 25% minimum, it would deny that right. Check any newer amendment or supplementary procedure."

def woodNotice := compare "woodmoor-notice" "Woodmoor · notice mailed 20 days before a meeting"
  "Published bylaws and 2026 C.R.S." "08041" notice
  ⟨wood,"Bylaws art. III, § 3",woodPdf,"The bylaws call for mailing written notice at least 20 days before the meeting."⟩
  "treat the timing of a notice mailed 20 days before the meeting as sufficient"
  (if timelyOwnerNotice 20 then .exemption else .prohibits) .exemption
  ["owner meeting","notice mailed 20 days before the meeting"] []
  "Twenty days falls in both timing windows. Under the cited state provision the maximum is still 50 days. This checks timing only."

def quorum := compare "woodmoor-quorum" "Woodmoor · quorum set by the bylaws"
  "Published bylaws and 2026 C.R.S." "08041"
  ⟨"Colorado","C.R.S. § 38-33.3-309(1)",title38,
    "The 20% default, or 10% for more than 1,000 unit owners, applies unless the bylaws provide otherwise."⟩
  ⟨wood,"Bylaws art. III, § 4",woodPdf,"One tenth of the votes constitute a quorum except as specified in the governing instruments."⟩
  "count 10 votes out of 100 toward satisfaction of the quorum"
  (if associationQuorum (some 1000) 100 10 100 then .exemption else .prohibits) .exemption
  ["valid 10% bylaw for this vote","10 of 100 eligible votes represented at the start","no different governing instrument applies"] []
  "When this statute governs and the bylaw validly sets the quorum, the default is displaced. This example supplies a valid bylaw and tests the arithmetic."

def emailUnknown := compare "gvr-email" "Green Valley Ranch · email for owners who requested it"
  "Published policy · applicability of its discretionary wording unresolved" "08031"
  ⟨"Colorado","C.R.S. § 38-33.3-308(2)(b)",title38,
    "When electronic means are available, email notice is required for owners who request it and provide an address. This paragraph excludes associations with time-share units."⟩
  ⟨gvr,"Business Meeting Conduct Policy, Owners’ Meetings ¶ 7",gvrPdf,
    "The policy states that email notice may be provided to owners who request it and give an address."⟩
  "send notice of the owners’ meeting by email to the requesting owner"
  (if needsEmail true true true false then .requires else .exemption) .prohibits
  ["no time-share units","electronic means available","owner requested email and supplied an address"]
  ["the association treats the clause as discretion to withhold this email notice"]
  "The word “may” leaves the implementation open. Withholding email on these facts would breach the modeled duty even if a timely printed notice was sent."

def proxyUnknown := compare "gvr-proxy" "Green Valley Ranch · proxy with a twelve-month term"
  "Published policy · longer term hypothetical" "08031"
  ⟨"Colorado","C.R.S. § 38-33.3-310(2)(b)",title38,"A proxy terminates after eleven months unless it specifies an earlier termination date."⟩
  ⟨gvr,"Business Meeting Conduct Policy, Owners’ Meetings ¶ 13",gvrPdf,
    "The policy says the proxy terminates at eleven months unless a different time frame appears on it."⟩
  "treat the twelve-month proxy as still valid at eleven months"
  (if proxyValid true false false false (some 12) 11 then .exemption else .prohibits) .requires
  ["eleven months have elapsed","dated proxy claims a twelve-month term","no fraud or notice of revocation"]
  ["the association reads the exception to preserve validity beyond eleven months"]
  "A shorter term fits the statute. Accepting a longer term would cross the eleven-month cap. This does not establish that the association enforces the longer reading."

def ballot := compare "central-ballot" "Central Park · secret ballot in a contested election"
  "Published meeting policy and 2026 C.R.S." "08031"
  ⟨"Colorado","C.R.S. § 38-33.3-310(1)(b)(I)(A), (II)",title38,
    "Contested executive board elections use secret ballots. There is an exception for election by delegates under governing documents and for time-share associations."⟩
  ⟨"Central Park Master Community Association","Conduct of Meetings Policy, Owner meetings, Voting ¶ 1",mcaPdf,
    "A contested board election with more candidates than positions shall use secret ballots."⟩
  "conduct the contested executive board vote by secret ballot"
  (if secretRequired false true false false true true false 0 100 then .requires else .exemption) .requires
  ["contested election conducted by owners without delegates","no time-share units"] []
  "Both texts require secrecy on this set of facts. The comparison does not assume that owners directly elect every director."

def speak := compare "castle-speaking" "Castle Pines · owner comments before a vote"
  "Posted meeting policy and 2026 C.R.S." "08035"
  ⟨"Colorado","C.R.S. § 38-33.3-308(2.5)(b)",title38,
    "Permit owner comments on an issue before the board votes. The board may make reasonable time restrictions and must allow reasonable representation of opposing views."⟩
  ⟨"Castle Pines Homes Association","Conduct of Meeting Policy, §§ 3–4",castlePdf,
    "The board permits comments on the discussion item before formal action and provides for a reasonable number from each side."⟩
  "allow a reasonable opportunity to speak before the vote" .requires .requires
  ["open board meeting","no time-share units","owners request to speak on an issue before the vote"] []
  "The statutory and posted requirements agree here. Limits on a general open forum do not resolve whether speakers had their opportunity on a particular agenda item."

def checks := [specialCall,woodNotice,quorum,emailUnknown,proxyUnknown,ballot,speak]

theorem outcomes : checks.map Comparison.finding =
    [.directContradiction,.compatibleInScenario,.compatibleInScenario,.needsReview,
     .needsReview,.compatibleInScenario,.compatibleInScenario] := by decide

end ColoradoLaw.Meetings
