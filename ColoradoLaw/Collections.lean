import ColoradoLaw.Associations

namespace ColoradoLaw.Collections

/- All currency inputs are integer cents. Rates use basis points. An elective
   policy branch describes only what happens if that election is exercised.
   Nothing here establishes actual practice or the operative version. -/

def assessmentCredit (assessments payment : Nat) := min assessments payment
def feesFirstCredit (assessments fees payment : Nat) :=
  min assessments (payment - fees)

theorem payment_order_matters_iff (assessments fees payment : Nat) :
    feesFirstCredit assessments fees payment < assessmentCredit assessments payment ↔
    0 < assessments ∧ 0 < fees ∧ 0 < payment ∧ payment < assessments + fees := by
  simp only [feesFirstCredit, assessmentCredit]
  omega

theorem payment_order_equal_when_paid_in_full (a f p : Nat) (h : a + f ≤ p) :
    feesFirstCredit a f p = assessmentCredit a p := by
  simp only [feesFirstCredit, assessmentCredit]
  omega

def annualSimple (monthly : Nat) := 12 * monthly

theorem monthly_limit (monthly : Nat) : annualSimple monthly ≤ 800 ↔ monthly ≤ 66 := by
  unfold annualSimple
  omega

theorem flexible_term (months : Nat) :
    (6 ≤ months ∧ 18 ≤ months) ↔ 18 ≤ months := by omega

def woodmoorTotal (initial days : Nat) := initial + 2500 * days

theorem architectural_cap (days : Nat) :
    woodmoorTotal 25000 days > 50000 ↔ days ≥ 11 := by
  unfold woodmoorTotal
  omega

theorem maintenance_cap (days : Nat) :
    woodmoorTotal 50000 days > 50000 ↔ days ≥ 1 := by
  unfold woodmoorTotal
  omega

/-- Only the two alternatives in § 209.5(7)(a)(III) after a qualifying offer.
    Passing this condition never suffices to authorize foreclosure. -/
inductive Response where
  | noAcceptance (daysSinceOffer : Nat)
  | accepted (missedBeyondGrace : Nat)

def responseCondition : Response → Bool
  | .noAcceptance days => decide (days > 30)
  | .accepted missed => decide (missed ≥ 3)

theorem response_boundaries :
    [.noAcceptance 30, .noAcceptance 31, .accepted 2, .accepted 3].map responseCondition
      = [false,true,false,true] := by decide

private def title := "https://olls.info/crs/crs2026-title-38.pdf"
private def coverage : Source := ⟨"Colorado","C.R.S. §§ 38-33.3-115 to -119",title,
  "Check creation date, community type, unit count, development rights, expense limits and elections. Section 117 extends the cited collections and governance provisions to many older communities, subject to exceptions."⟩

private def castle (sectionNo reading : String) : Source :=
  ⟨"Castle Pines Homes Association","Collection Policy § " ++ sectionNo ++ " (2014)",
   "https://thevillagecastlepines.com/wp-content/uploads/2024/05/CollectionPolicy.pdf",reading⟩

private def woodmoor : Source :=
  ⟨"Woodmoor Improvement Association","WIA Schedule of Fines, p. 1",
   "https://woodmoor.org/download/60/governing-documents/15073/wia-schedule-of-fines.pdf",
   "The schedule lists $250 for an architectural violation and $500 for exterior maintenance. Each row adds $25 per day if an uncured violation persists after a specified date."⟩

private def woodmoorRules : Source :=
  ⟨"Woodmoor Improvement Association","WIA Rules and Regulations, D. Fines and Sanctions (May 27, 2026)",
   "https://woodmoor.org/download/60/governing-documents/20125/wia-rules-and-regulations-final-adopted.pdf",
   "The rules say that each day of a continuing violation may be considered a separate violation. They describe a fine as a personal obligation that may create a lien which may be foreclosed. The document also states that WIA complies with state law."⟩

private def mca (sectionName reading : String) : Source :=
  ⟨"Central Park Master Community Association","Collection Policy, " ++ sectionName ++ " (October 2025)",
   "https://www.mca80238.com/s/Policy-Adopting-Procedures-for-Collection-Of-Unpaid-Assessments.pdf",reading⟩

private def paymentSource : Source := ⟨"Colorado","C.R.S. § 38-33.3-316.3(4)",title,
  "With unpaid assessments and other unpaid charges, a payment to the association goes first to assessments. Only the remainder goes to other amounts."⟩

private def rateSource : Source := ⟨"Colorado","C.R.S. § 38-33.3-209.5(8)(a)",title,
  "An association may not charge more than eight percent per year in interest on unpaid assessments, fines or fees."⟩

private def termSource : Source := ⟨"Colorado","C.R.S. § 38-33.3-316.3(2)",title,
  "The negotiated plan must permit repayment of the deficiency in equal installments over at least eighteen months."⟩

/-- The state bars the specified action if it fails the indicated test.
    A passing action clears only that test. The private side is the outcome
    of applying the selected clause literally on the specified facts. -/
private def comparePolicy (id name subject : String) (regions : List String)
    (state policy : Source) (facts : List String) (fails : Bool) (why : String)
    (support : List Source := []) : Comparison :=
  let covered := "2026 event in a community covered by the cited statute"
  let reading := "apply the posted provision as described, without a controlling amendment or override"
  { id := "collections-" ++ id
    title := name
    period := "Posted policy tested against 2026 law · actual enforcement unverified"
    jurisdictionIds := "08" :: regions
    higher := ⟨state,subject,if fails then .prohibits else .exemption,⟨covered :: facts,[]⟩⟩
    lower := ⟨policy,subject,.requires,⟨reading :: policy.authority :: facts,[]⟩⟩
    scenario := ⟨covered :: reading :: policy.authority :: facts,[]⟩
    explanation := why
    supportingSources := support ++ [coverage] }

private def rates := ["past-due assessment unpaid for twelve full months","unchanged principal","no compounding"]

def castleInterest := comparePolicy "castle-interest" "Castle Pines · interest on assessments"
  "charge 2% monthly interest for twelve months" ["08035"] rateSource
  (castle "3" "An overdue assessment bears interest from the due date at two percent per month.")
  rates (decide (annualSimple 200 > 800))
  "At simple interest, 2% monthly is 24% over a year. For $1,000 outstanding, that gives $240 against a state ceiling of $80. The posted scan dates to 2014. Confirm any later collection policy before applying it."

def centralInterest := comparePolicy "central-interest" "Central Park · annual interest rate"
  "charge 8% annual interest" ["08031","08001"] rateSource
  (mca "Late Charges" "For a sufficiently overdue assessment the stated annual rate is eight percent.")
  rates (decide (800 > 800))
  "Eight percent per year meets the rate ceiling exactly. The computation excludes late fees and does not test compounding."

private def paymentFacts :=
  ["owner-occupant pays the association directly before judgment","$100 unpaid assessments",
   "$40 in legal fees due","$60 unrestricted payment","no other amounts due"]

def castlePayment := comparePolicy "castle-payment" "Castle Pines · payment credited to fees first"
  "credit only $20 to assessments from the $60 payment" ["08035"] paymentSource
  (castle "6" "The association reserves a choice to credit legal fees and other costs before assessments.")
  ("association exercises the fees-first option" :: paymentFacts)
  (decide (feesFirstCredit 10000 4000 6000 < assessmentCredit 10000 6000))
  "With $100 due in assessments and $40 in fees, applying $60 to fees first credits just $20 to assessments. State law requires all $60 there. Only exercising that option conflicts in this example. Paying the full $140 would erase the difference."

def highlandsPayment := comparePolicy "highlands-payment" "Highlands Ranch · assessments credited first"
  "credit $60 of the payment to assessments" ["08035"] paymentSource
  ⟨"Highlands Ranch Community Association","Collection Policy § 7 (August 2022)",
    "https://hrcaonline.org/Portals/0/Documents/governing/collection-policy.pdf",
    "The association directs payments first to unpaid assessments and the remainder to other charges."⟩
  paymentFacts (decide (6000 < assessmentCredit 10000 6000))
  "The $60 payment reduces the $100 assessment balance to $40. The $40 in fees remains unpaid under both readings."

private def termFacts :=
  ["owner-occupant negotiating a first payment plan","equal monthly payments offered for eighteen months",
   "qualifying delinquent account","timely acceptance"]

def castleTerm := comparePolicy "castle-term" "Castle Pines · six-month minimum and longer plans"
  "offer an eighteen-month repayment option" ["08035"] termSource
  (castle "7(b)" "The policy calls for equal installments over at least six months.")
  ("account at least three months delinquent" :: termFacts) (decide (18 < 18))
  "The phrase ‘at least six months’ leaves room for eighteen. A plan offering only six would fail the state minimum. The two minimum terms can both be met."

def centralTerm := comparePolicy "central-term" "Central Park · minimum repayment period"
  "offer an eighteen-month repayment option" ["08031","08001"] termSource
  (mca "Repayment Plan" "The policy calls for a minimum of eighteen months, allowing a longer term with approval.")
  termFacts (decide (18 < 18))
  "The eighteen-month option meets both minimum periods. This scenario addresses duration alone."

private def violationFacts :=
  ["owner of a unit","one continuous architectural covenant violation","no public health or safety threat",
   "applicable notice, hearing and cure requirements met","$25 recurring charge classified as a fine"]

def dailyFine := comparePolicy "woodmoor-daily" "Woodmoor · fines on consecutive days"
  "impose a fine every day for the same continuing violation" ["08041"]
  ⟨"Colorado","C.R.S. § 38-33.3-209.5(1.7)(b)(I)(B)",title,
    "The association may not impose fines for governing-document violations on a daily basis against a unit owner."⟩
  woodmoor ("levied on each of two successive days" :: violationFacts) true
  "The schedule adds $25 every day. If this is a daily fine against the owner, the frequency conflicts even before total fines reach $500. Check how the association classifies the charge and whether a replacement schedule controls." [woodmoorRules]

def fineCap := comparePolicy "woodmoor-cap" "Woodmoor · total fine for a single violation"
  "impose $525 in fines for one non-safety violation" ["08041"]
  ⟨"Colorado","C.R.S. § 38-33.3-209.5(1.7)(b)(III)(A)",title,
   "For a violation outside the public health and safety category, the total fines for that violation may not exceed $500."⟩
  woodmoor ("$250 initial architectural fine plus eleven $25 charges" :: violationFacts)
  (decide (woodmoorTotal 25000 11 > 50000))
  "Ten daily additions reach $500 and the eleventh reaches $525. This cap comparison assumes one continuous violation throughout. Treating separate incidents as separate violations would change the analysis. The daily-frequency test is independent." [woodmoorRules]

def fineForeclosure := comparePolicy "woodmoor-foreclosure" "Woodmoor · foreclosure for fines alone"
  "foreclose a statutory lien securing only a covenant fine" ["08041"]
  ⟨"Colorado","C.R.S. § 38-33.3-209.5(8)(c)",title,
    "An assessment lien cannot be foreclosed for fines alone or for those fines and their associated collection costs or attorney fees."⟩
  woodmoorRules ["all assessments paid","only an unpaid fine remains","association elects to pursue foreclosure",
    "foreclosure wording read to extend to this fine alone"] true
  "Under the broad reading, carrying out the foreclosure would clash with the statute. Recording a lien is distinct from foreclosing. The policy can be read subject to state limits, and the example supplies no evidence of actual foreclosure."
  [⟨"Colorado","C.R.S. § 38-33.3-316(1)(a)",title,
    "A fine may be subject to a statutory lien without being subject to foreclosure under the act."⟩]

def conflicts := [castleInterest,castlePayment,dailyFine,fineCap,fineForeclosure]
def compatible := [centralInterest,highlandsPayment,castleTerm,centralTerm]

theorem conflicts_checked :
    conflicts.map Comparison.finding = List.replicate 5 .directContradiction := by decide

theorem compatible_checked :
    compatible.map Comparison.finding = List.replicate 4 .compatibleInScenario := by decide

theorem no_current_finding_without_application :
    conflicts.all (fun x => assess x.higher x.lower ⟨x.scenario.present.erase "apply the posted provision as described, without a controlling amendment or override", []⟩ none
      == .needsReview) = true := by decide

end ColoradoLaw.Collections
