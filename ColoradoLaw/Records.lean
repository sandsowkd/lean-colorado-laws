import ColoradoLaw.Cases

namespace ColoradoLaw.Records

/- C.R.S. § 24-72-205. The payment components here are separate.
   Money is in cents. A missing result means this cap cannot be used.
   Callers first establish the right of inspection and the relevant date. -/
inductive Format where
  | standardPaper (pages : Nat)
  | electronic
  | other (actual : Nat)
  | specialFee
  deriving DecidableEq, Repr

def copyCap : Format → Option Nat
  | .standardPaper n => some (25 * n)
  | .electronic => some 0
  | .other actual => some actual
  | .specialFee => none

def satisfies (f : Format) (fee : Nat) : Option Bool :=
  (copyCap f).map fun cap => decide (fee ≤ cap)

theorem paper_exact (n fee : Nat) :
    satisfies (.standardPaper n) fee = some true ↔ fee ≤ 25*n := by
  simp [satisfies,copyCap]

theorem electronic_pages (charge : Nat) :
    satisfies .electronic charge = some true ↔ charge = 0 := by
  simp [satisfies,copyCap]

theorem unknown_is_not_zero : satisfies .specialFee 0 = none := rfl

/-- § 205(6). Assume whole hours of qualifying work on one request. The current
    inflation-adjusted maximum and actual published rate are both inputs. -/
def researchCap (publishedBefore : Bool) (hours postedRate adjustedMax : Nat) :=
  if publishedBefore then (hours - 1) * min postedRate adjustedMax else 0

theorem first_hour_free (pub : Bool) (hours posted adjusted : Nat) (h : hours ≤ 1) :
    researchCap pub hours posted adjusted = 0 := by
  simp [researchCap, Nat.sub_eq_zero_of_le h]

theorem unpublished_free (hours posted adjusted : Nat) :
    researchCap false hours posted adjusted = 0 := rfl

theorem adjusted_limit (pub : Bool) (hours posted adjusted : Nat) :
    researchCap pub hours posted adjusted ≤ (hours-1)*adjusted := by
  cases pub
  · exact Nat.zero_le _
  · exact Nat.mul_le_mul_left _ (Nat.min_le_right _ _)

/-- A conservative interpretation grants the first 100 hard-copy pages free.
    Below or at 25 cents, this uses the highest ordinary rate in policy KDB.
    Above it, this uses the stated actual-cost branch. -/
def poudreCharge (pages unitCost : Nat) := (pages - 100) * max 25 unitCost

theorem ordinary_rate_safe (pages unitCost : Nat) (h : unitCost ≤ 25) :
    satisfies (.standardPaper pages) (poudreCharge pages unitCost) = some true := by
  rw [paper_exact]
  simp only [poudreCharge, Nat.max_eq_left h]
  omega

theorem forty_cent_boundary (pages : Nat) :
    satisfies (.standardPaper pages) (poudreCharge pages 40) = some false ↔ pages ≥ 267 := by
  simp [poudreCharge,satisfies,copyCap, show max 25 40 = 40 by decide]
  omega

theorem all_billed_at_least_as_much (pages unitCost : Nat) :
    poudreCharge pages unitCost ≤ pages * max 25 unitCost :=
  Nat.mul_le_mul_right _ (Nat.sub_le _ _)

theorem example_amount :
    poudreCharge 300 40 = 8000 ∧ copyCap (.standardPaper 300) = some 7500 := by decide

/-- The statutory paper-copy limit does not govern an HOA. Under § 38-33.3-317(4),
    the applicable estimate is an input and reasonableness is an additional test.
    A time-share community is outside this test of the 2021 amendment. -/
def ownerCharge (timeShares reasonable : Bool) (estimate fee : Nat) : Option Bool :=
  if timeShares then none else some (reasonable && decide (fee ≤ estimate))

theorem cost_overrun (reasonable : Bool) (estimate actual : Nat) (h : actual > estimate) :
    ownerCharge false reasonable estimate actual = some false := by
  simp [ownerCharge,Nat.not_le_of_gt h]

theorem estimate_change (initial revised actual : Nat) (h : initial < actual) (h' : actual ≤ revised) :
    ownerCharge false true initial actual = some false ∧
    ownerCharge false true revised actual = some true :=
  ⟨cost_overrun _ _ _ h, by simp [ownerCharge,h']⟩

inductive OwnerRecord where
  | vote | workContract | annualStatement | taxReturn | generalCommunication
  deriving DecidableEq, Repr

/-- § 317(1)(g),(l),(n),(p). Age in completed rule-specific years from the
    relevant event, for available records. Expiration of one minimum does not
    authorize destruction, and current contracts have an additional rule. -/
def minimumYears : OwnerRecord → Nat
  | .vote => 1
  | .workContract => 2
  | .annualStatement | .generalCommunication => 3
  | .taxReturn => 7

def retain (kind : OwnerRecord) (age : Nat) (currentContract : Bool) :=
  decide (age < minimumYears kind) || (kind == .workContract && currentContract)

theorem current_contract (age : Nat) : retain .workContract age true = true := by
  simp [retain]

theorem duration (k : OwnerRecord) (age : Nat) :
    retain k age false = true ↔ age < minimumYears k := by simp [retain]

/-- § 317(3.5). A member's personal contact details can be published to
    community members with consent. This does not open a right of inspection. -/
inductive PrivateField where
  | phone | email | bank | governmentID | medical | personnel | salary
  deriving DecidableEq

def contactException (field : PrivateField) (priorWritten withdrawn internalAudience : Bool) :=
  (field == .phone || field == .email) && priorWritten && !withdrawn && internalAudience

theorem only_contact (field : PrivateField) (written withdrawn internal : Bool) :
    contactException field written withdrawn internal = true ↔
    (field = .phone ∨ field = .email) ∧ written = true ∧ withdrawn = false ∧ internal = true := by
  simp [contactException,and_assoc]

/-- § 317(4.5). Evaluate after the deadline, counting full calendar days
    since both receipt and any required payment. No damages amount inferred. -/
def lateAccess (timeShares certifiedReturn valid paid stillDenied : Bool) (elapsed : Nat) :=
  !timeShares && certifiedReturn && valid && paid && stillDenied && decide (30 < elapsed)

theorem late_exact (t c v p d : Bool) (n : Nat) :
    lateAccess t c v p d n = true ↔
    t = false ∧ c = true ∧ v = true ∧ p = true ∧ d = true ∧ 31 ≤ n := by
  simp [lateAccess,and_assoc] <;> intros <;> omega

/-- § 317(9). A covered turnover after the effective date. The 45-day
    period is separate from business days in default, which must be supplied. -/
def turnoverOK (day fee : Nat) (complete : Bool) :=
  decide (day ≤ 45 ∧ fee = 0) && complete

def dailyComponent (differentAgreement : Bool) (businessDaysInDefault : Nat) : Option Nat :=
  if differentAgreement then none else some (25000 * businessDaysInDefault)

theorem turnover_iff (day fee : Nat) (complete : Bool) :
    turnoverOK day fee complete = true ↔ day ≤ 45 ∧ fee = 0 ∧ complete = true := by
  simp [turnoverOK,and_assoc]

theorem daily_increment (d : Nat) :
    dailyComponent false (d+1) = (dailyComponent false d).map (· + 25000) := by
  simp [dailyComponent, Nat.mul_add]

end ColoradoLaw.Records

namespace ColoradoLaw.Records

private def t24 := "https://olls.info/crs/crs2026-title-24.pdf"
private def t38 := "https://olls.info/crs/crs2026-title-38.pdf"
private def psd := "https://resources.finalsite.net/images/v1782928233/psdschoolsorg9/ooupqfu1v41axqoelatl/KDB1.pdf"
private def sv := "https://www.svvsd.org/wp-content/uploads/2020/11/KDB_R.pdf"
private def gvr := "https://www.gvrhoa.com/_files/ugd/35c3df_311a211277c44675b7a1ca73ee66640e.pdf"
private def hrca := "https://hrcaonline.org/Portals/0/Documents/governing/inspection-of-records-policy.pdf"
private def mca := "https://www.mca80238.com/s/2024-Policy-on-Procedures-for-the-Retention-and-Inspection-of-Records.pdf"

private def districts : Source := ⟨"Colorado","C.R.S. § 24-72-202(5), (6)",t24,
  "A school district is a political subdivision. Check whether the particular writing is a public record subject to inspection."⟩
private def publicFee : Source := ⟨"Colorado","C.R.S. § 24-72-205(1), (3)–(5)",t24,
  "The ordinary copy fee cannot exceed 25 cents per standard page. Different rules can govern a specific fee prescribed by law, a certified transcript, data manipulation, nonstandard formats and special computer output."⟩
private def poudrePolicy : Source := ⟨"Poudre School District","Policy KDB, p. 4 (revised July 2022)",psd,
  "For hard copies in excess of 100 pages, the district sets a 25-cent limit unless actual copying cost is higher. In that case the policy directs the district to charge actual cost."⟩
private def vrain : Source := ⟨"St. Vrain Valley School District","KDB-R, Fees 1 and 5, pp. 2–3",sv,
  "The schedule states 25 cents per photocopied page unless actual costs exceed that amount. It does not specify a replacement amount in that sentence."⟩
private def ordinary := ["ordinary public records open to inspection","standard paper pages",
  "no specifically prescribed fee, transcript or special computer output","no research, data manipulation or mailing charges"]

def poudre : Comparison where
  id := "school-records-poudre"
  title := "Poudre · actual costs for standard paper copies"
  jurisdictionIds := ["08","school-0803990"]
  period := "Published July 2022 wording tested against 2026 state law"
  higher := ⟨publicFee,"charge $80 for 300 standard pages",
    if satisfies (.standardPaper 300) (poudreCharge 300 40) == some false then .prohibits else .exemption,
    ⟨ordinary,[]⟩⟩
  lower := ⟨poudrePolicy,"charge $80 for 300 standard pages",.requires,
    ⟨["district applies the actual-cost clause","300 copies at 40 cents each","first 100 pages free"],[]⟩⟩
  scenario := ⟨ordinary ++ ["district applies the actual-cost clause","300 copies at 40 cents each","first 100 pages free"],[]⟩
  supportingSources := [districts]
  explanation := "Even with 100 free pages, 200 billed at 40 cents cost $80. The state ceiling for all 300 is $75. At that unit cost the total first crosses the ceiling at 267 pages. The figures are hypothetical. Verify actual practice, current policy and any special fee law."

def stVrain : Comparison where
  id := "school-records-vrain"
  title := "St. Vrain Valley · copying above 25 cents"
  jurisdictionIds := ["08","school-0805370"]
  period := "KDB-R copying schedule · application unresolved"
  higher := ⟨publicFee,"charge 40 cents for one standard page",.prohibits,⟨ordinary,[]⟩⟩
  lower := ⟨vrain,"charge 40 cents for one standard page",.requires,
    ⟨["copying cost of 40 cents","the exception is applied to require the full 40 cents for a standard page"],[]⟩⟩
  scenario := ⟨ordinary ++ ["copying cost of 40 cents"],[]⟩
  supportingSources := [districts]
  explanation := "The district describes an exception without assigning a new price in that sentence. The outcome depends on its application. Charging 40 cents for an ordinary standard page under this schedule alone would exceed the cap by 15 cents."

private def consistent (id label : String) (geo : List String) (state other : Source)
    (subject : String) (facts : List String) (note : String) (effect := Effect.prohibits) : Comparison :=
  { id, title := label, jurisdictionIds := "08" :: geo
    period := "Published policy compared with 2026 state law"
    higher := ⟨state,subject,effect,⟨facts,[]⟩⟩
    lower := ⟨other,subject,effect,⟨other.authority :: facts,[]⟩⟩
    scenario := ⟨other.authority :: facts,[]⟩
    explanation := note }

private def firstHour (key label geo : String) (district : Source) : Comparison :=
  consistent ("school-records-hour-" ++ key) (label ++ " · first hour of research") [geo]
    ⟨"Colorado","C.R.S. § 24-72-205(6)",t24,
      "The first hour of research and retrieval is free. Afterward the published policy and the periodically adjusted state maximum constrain the rate."⟩
    district "charge for research during the first hour" ["one request for public records","one hour of ordinary research and retrieval"]
    "The first hour carries no research fee under either rule. An estimate, a deposit or other service requires a separate analysis. This test makes no finding on current indexed rates."

private def email : Comparison :=
  consistent "school-records-email" "St. Vrain Valley · email transmission" ["school-0805370"]
    ⟨"Colorado","C.R.S. § 24-72-205(1)(b)",t24,"A custodian may not charge a fee for transmitting public records by email."⟩
    ⟨vrain.authority,"KDB-R, Fees 2",sv,"The district charges for mailing but specifies no transmission fee for email."⟩
    "impose an email transmission fee" ["responsive public record","delivery by email"]
    "Both rules exclude an email transmission fee. Fees for eligible research are a separate component."

private def ownerScope : Source := ⟨"Colorado","C.R.S. §§ 38-33.3-115 to -119 and -317(8)",t38,
  "Confirm the community, date, applicable exceptions and any election. The 2021 copy-charge amendment does not apply to associations with time-share units."⟩
private def ownerFee : Source := ⟨"Colorado","C.R.S. § 38-33.3-317(4), (8)",t38,
  "Charges must be reasonable and cannot exceed the estimated production and reproduction costs, including copying, mailing and necessary special processing."⟩

private def overrun (id title : String) (geo : List String) (policy : Source) : Comparison :=
  let subject := "charge a total of $14 for the copies"
  let opening := ["covered association without time-share units","$10 initial deposit and estimate","$14 actual cost"]
  { id := "hoa-records-" ++ id
    title := title ++ " · copy charges above the deposit"
    period := "Unresolved basis for the final estimate"
    jurisdictionIds := "08" :: geo
    higher := ⟨ownerFee,subject,
      if ownerCharge false true 1000 1400 == some false then .prohibits else .exemption,
      ⟨["covered association without time-share units","the original $10 remains the governing estimate"],[]⟩⟩
    lower := ⟨policy,subject,.requires,⟨opening,[]⟩⟩
    scenario := ⟨opening,[]⟩
    supportingSources := [ownerScope]
    explanation := "If the original estimate still controls, collecting the additional $4 exceeds it. If a valid revised estimate covers $14, that arithmetic conflict falls away. Check whether an update was made and allowed, the reasonableness of the charge and which policy governs." }

private def centralName := "Central Park Master Community Association"
private def hrName := "Highlands Ranch Community Association"
private def greenName := "Green Valley Ranch HOA"
private def topUp := "Owners owe actual copying costs. The policy permits an estimated deposit, requests the difference before delivery if costs rise and refunds any excess."

private def gvrFees : Comparison :=
  { consistent "hoa-records-green" "Green Valley Ranch · estimated copying costs" ["08031"]
      ownerFee ⟨greenName,"Inspection policy § 5, January 2026",gvr,
        "The association may charge reasonable costs up to the estimated costs of production and reproduction."⟩
      "charge more than the estimated copying costs" ["covered community without time-share units","unchanged estimate"]
      "Both provisions cap the copying charge at estimated costs. Neither requires an association to charge that maximum." with
    supportingSources := [ownerScope] }

private def retention (key title : String) (geo : List String) (policy : Source)
    (kind : OwnerRecord) (law : Source) (desc : String) (age : Nat) : Comparison :=
  consistent ("hoa-records-" ++ key) title geo law policy desc
    [s!"record age of {age} completed years","covered association","available records"]
    "The published retention period covers this record. Other disclosure, confidentiality and preservation rules may apply."
    (if retain kind age false then .requires else .exemption)

private def ballots : Source := ⟨"Colorado","C.R.S. § 38-33.3-317(1)(n)",t38,
   "Keep ballots, proxies and voting records for one year after the election, action or vote."⟩
private def financial : Source := ⟨"Colorado","C.R.S. § 38-33.3-317(1)(g)",t38,
   "Maintain the past three years of financial statements and seven years of tax returns to the extent available."⟩

def checks := [
  poudre,stVrain,
  firstHour "poudre" "Poudre" "school-0803990" ⟨poudrePolicy.authority,"KDB, p. 4",psd,
    "The policy describes $33 per hour for research time beyond the first hour."⟩,
  firstHour "vrain" "St. Vrain Valley" "school-0805370" ⟨vrain.authority,"KDB-R, Fees 3 and 5",sv,
    "The first hour is free. The schedule lists $41.37 per hour afterward."⟩,
  email,
  overrun "hrca" "Highlands Ranch" ["08035"] ⟨hrName,"Resolution 17-01-02, Fees/Costs",hrca,topUp⟩,
  overrun "central" "Central Park" ["08031","08001"] ⟨centralName,"Records policy, Fees/Costs",mca,topUp⟩,
  gvrFees,
  retention "vote" "Central Park · recent election ballots" ["08031","08001"]
    ⟨centralName,"Records policy § 2 and retention schedule",mca,"Voting records are kept for one year after the election, vote or action."⟩
    .vote ballots "keep ballots six months after the vote" 0,
  retention "tax" "Highlands Ranch · tax returns" ["08035"]
    ⟨hrName,"Resolution 17-01-02, § 1",hrca,"The list includes available tax returns for the last seven years."⟩
    .taxReturn financial "retain an available six-year-old tax return" 6,
  retention "statements" "Green Valley Ranch · financial statements" ["08031"]
    ⟨greenName,"Inspection policy § 1(j)",gvr,"The list includes financial statements for the past three years."⟩
    .annualStatement financial "maintain a two-year-old annual financial statement" 2,
  retention "contract" "Green Valley Ranch · completed contracts" ["08031"]
    ⟨greenName,"Inspection policy § 1",gvr,"The list includes contracts for work performed within the prior two years."⟩
    .workContract ⟨"Colorado","C.R.S. § 38-33.3-317(1)(l)",t38,
      "Maintain current written contracts and contracts for work performed within the immediately preceding two years."⟩
    "maintain a contract for work completed a year ago" 1]

theorem outcomes : checks.map Comparison.finding =
    [.directContradiction,.needsReview,.compatibleInScenario,.compatibleInScenario,
     .compatibleInScenario,.needsReview,.needsReview,.compatibleInScenario,
     .compatibleInScenario,.compatibleInScenario,.compatibleInScenario,.compatibleInScenario] := by decide

end ColoradoLaw.Records
