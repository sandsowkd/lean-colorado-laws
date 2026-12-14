import ColoradoLaw.Collections
namespace ColoradoLaw.Education

/- Colorado 2026 C.R.S. §§ 22-33-102(3.5), -103, -104, -104.5.
   The predicates below concern discrete requirements. A passing test does
   not establish compliance with the rest of the Education Code. Ages are
   completed years at the indicated dates, absences are whole days. -/

inductive Level where
  | halfDayK | fullDayK | elementary | secondary
  deriving DecidableEq, Repr

def instructionalHours : Level → Nat
  | .halfDayK => 450
  | .fullDayK => 900
  | .elementary => 968
  | .secondary => 1056

def compulsoryAge (augustFirst current : Nat) : Bool :=
  decide (6 ≤ augustFirst ∧ current < 17)

def freeTuitionAge (current : Nat) : Bool := decide (6 ≤ current ∧ current < 21)

theorem compulsory_within_tuition_ages (a n : Nat) (elapsed : a ≤ n)
    (required : compulsoryAge a n = true) : freeTuitionAge n = true := by
  simp [compulsoryAge, freeTuitionAge] at *
  omega

theorem older_resident (a n : Nat) (h : 17 ≤ n) (h' : n < 21) :
    compulsoryAge a n = false ∧ freeTuitionAge n = true := by
  simp [compulsoryAge, freeTuitionAge]; omega

def calendarDays (days : Nat) (priorApproval : Bool) : Bool :=
  decide (160 ≤ days) || priorApproval

structure ExceptionFacts where
  temporarilyIllOrInjured : Bool := false
  administratorApproved : Bool := false
  independentOrParochialDays : Nat := 0
  basicAcademicEducation : Bool := false
  extendedDisabilityOrDisorder : Bool := false
  lawfulSuspensionExpulsionOrDenial : Bool := false
  qualifyingCertificateOrWorkPermit : Bool := false
  courtOrLawEnforcementCustody : Bool := false
  publicSchoolWorkStudy : Bool := false
  graduatedTwelfth : Bool := false
  homeWithLicensedTeacher : Bool := false
  qualifyingHomeProgram : Bool := false
  stateBoardApprovedFewerDays : Bool := false
  qualifyingHarassmentAbsence : Bool := false
  deriving Repr

def ExceptionFacts.independent (x : ExceptionFacts) :=
  decide (172 ≤ x.independentOrParochialDays) && x.basicAcademicEducation

def ExceptionFacts.home (x : ExceptionFacts) := x.homeWithLicensedTeacher || x.qualifyingHomeProgram

def ExceptionFacts.exempt (x : ExceptionFacts) :=
  x.temporarilyIllOrInjured || x.administratorApproved || x.independent ||
  x.extendedDisabilityOrDisorder || x.lawfulSuspensionExpulsionOrDenial ||
  x.qualifyingCertificateOrWorkPermit || x.courtOrLawEnforcementCustody ||
  x.publicSchoolWorkStudy || x.graduatedTwelfth || x.home ||
  x.stateBoardApprovedFewerDays || x.qualifyingHarassmentAbsence

/-- § 104(2)(d) imposes a separate responsibility during a remainder-of-year
    expulsion. This test assumes the child of compulsory age was so expelled. -/
def expulsionParentTest (x : ExceptionFacts) (subsectionOneMet : Bool) :=
  subsectionOneMet || x.independent || x.home

def needsMoreHours (a n : Nat) (x : ExceptionFacts) (online : Bool)
    (grade : Level) (hours : Nat) :=
  compulsoryAge a n && !x.exempt && !online && decide (hours < instructionalHours grade)

theorem independent_threshold (d : Nat) (basic : Bool) :
    (ExceptionFacts.independent {independentOrParochialDays := d, basicAcademicEducation := basic}) = true
    ↔ d ≥ 172 ∧ basic = true := by simp [ExceptionFacts.independent]

theorem hours_test (a n : Nat) (x : ExceptionFacts) (online : Bool) (grade : Level) (h : Nat) :
    needsMoreHours a n x online grade h = true ↔
    6 ≤ a ∧ n < 17 ∧ x.exempt = false ∧ online = false ∧ h < instructionalHours grade := by
  simp [needsMoreHours, compulsoryAge, and_assoc]

example : needsMoreHours 12 12 {lawfulSuspensionExpulsionOrDenial := true} false .secondary 0 = false ∧
    expulsionParentTest {lawfulSuspensionExpulsionOrDenial := true} false = false := by decide

/-- The two totals exclude excused absences including suspensions and expulsions.
    The unit of counting partial days remains outside this predicate. -/
def habitual (a n month year : Nat) :=
  compulsoryAge a n && decide (month ≥ 4 ∨ year ≥ 10)

def districtHabitual (a n month year : Nat) :=
  decide (a > 5 ∧ n ≤ 16 ∧ (year > 9 ∨ month > 3))

theorem same_whole_day_threshold (a n month year : Nat) :
    habitual a n month year = districtHabitual a n month year := by
  apply Bool.eq_iff_iff.mpr
  simp [habitual, compulsoryAge, districtHabitual]
  omega

/-- A parent intending to provide a nonpublic home program under (3)(e).
    These cutoffs separate notice from the duty to start the program. -/
def noticeAge (n : Nat) := decide (6 ≤ n ∧ n < 16)
def programAge (n : Nat) := decide (7 ≤ n ∧ n < 16)

theorem different_start_ages (n : Nat) :
    noticeAge n ≠ programAge n ↔ n = 6 := by
  rw [Ne, Bool.eq_iff_iff]
  simp only [noticeAge, programAge, decide_eq_true_eq]
  omega

def homeInstruction (days hours : Nat) :=
  decide (172 ≤ days ∧ 4 * days ≤ hours)

theorem home_minimum (days hours : Nat) (h : homeInstruction days hours = true) :
    688 ≤ hours := by
  simp [homeInstruction] at h
  omega

theorem total_alone_insufficient : homeInstruction 173 688 = false := by decide

def evaluatedGrade (grade : Nat) := [3,5,7,9,11].contains grade

theorem grade_schedule (n : Nat) :
    evaluatedGrade n = true ↔ 3 ≤ n ∧ n ≤ 11 ∧ n % 2 = 1 := by
  simp [evaluatedGrade]
  omega

inductive Progress where
  | qualifiedEvaluation (sufficient : Bool)
  | initialTest (percentileHundredths : Nat)
  | completedRetest (percentileHundredths : Nat)
  | declinedRetestAfterLowScore
  deriving Repr

inductive Next where
  | continueExemption | offerRetest | requirePlacement
  deriving DecidableEq, Repr

/-- § 104.5(5)(a). Assumes a valid assessment submitted to the appropriate district. -/
def action : Progress → Next
  | .qualifiedEvaluation ok => if ok then .continueExemption else .requirePlacement
  | .initialTest score => if score > 1300 then .continueExemption else .offerRetest
  | .completedRetest score => if score > 1300 then .continueExemption else .requirePlacement
  | .declinedRetestAfterLowScore => .requirePlacement

theorem no_immediate_placement (score : Nat) :
    action (.initialTest score) ≠ .requirePlacement := by
  by_cases h : score > 1300 <;> simp [action, h]

theorem retest_boundary (score : Nat) : action (.completedRetest score) = .requirePlacement ↔
    score ≤ 1300 := by simp [action]

theorem alternative_evaluation :
    action (.qualifiedEvaluation true) = .continueExemption ∧
    action (.qualifiedEvaluation false) = .requirePlacement := by decide

private def title22 := "https://olls.info/crs/crs2026-title-22.pdf"
private def boulder := "https://www.bvsd.org/about/board-of-education/policies/policy/~board/j-policies/post/"
private def poudre := "https://resources.finalsite.net/images/v1782928163/psdschoolsorg9/e82yeillfak3lhgds46w/IHBG.pdf"
private def vrain := "https://www.svvsd.org/wp-content/uploads/2020/11/IHBG.pdf"
private def bname := "Boulder Valley School District"
private def pname := "Poudre School District"
private def vname := "St. Vrain Valley School District"

private def joint (id region name subject : String) (state district : Source) (facts : List String)
    (detail : String) (effect : Effect := .requires) : Comparison :=
  { id := "school-" ++ id
    title := name
    period := "Published district policy · 2026 C.R.S."
    jurisdictionIds := ["08",region]
    higher := ⟨state,subject,effect,⟨facts,[]⟩⟩
    lower := ⟨district,subject,effect,⟨district.authority :: facts,[]⟩⟩
    scenario := ⟨district.authority :: facts,[]⟩
    explanation := detail }

private def truancy (id region : String) (policy : Source) : Comparison :=
  joint id region (policy.authority ++ " · whole-day truancy threshold")
    "count the pupil as habitually truant"
    ⟨"Colorado","C.R.S. § 22-33-102(3.5)",title22,
      "Four unexcused absences in a month or ten in an academic year meet the threshold at compulsory ages. Suspensions and expulsions are excused."⟩
    policy ["age ten throughout the school year","four full unexcused days in one calendar month",
      "no other absences","no suspension or expulsion"]
    "Both definitions classify a ten-year-old with four whole unexcused days in the same month. The thresholds also agree at ten during a school year. Partial-day counting is outside this comparison."

private def dailyReading := "The policy counts four total unexcused days in a month or ten in the school year for a student of compulsory attendance age."
def bTruant := truancy "bvsd-truancy" "school-0802490" ⟨bname,"Policy JH",boulder ++ "jh",dailyReading⟩
def pTruant := truancy "poudre-truancy" "school-0803990"
  ⟨pname,"Policy JH/JHB","https://resources.finalsite.net/images/v1782928192/psdschoolsorg9/uesmox9oy1i15luvhz2q/JH_JHB.pdf",dailyReading⟩
def vTruant := truancy "vrain-truancy" "school-0805370"
  ⟨vname,"Policy JHB","https://www.svvsd.org/wp-content/uploads/2020/11/JHB-1.pdf",dailyReading⟩

private def retest (id region : String) (policy : Source) := joint id region
  (policy.authority ++ " · score at the 13th percentile")
  "offer an opportunity for retesting before requiring placement"
  ⟨"Colorado","C.R.S. § 22-33-104.5(5)(a)(I)",title22,
   "At or below the 13th percentile the child must be given the opportunity for a retest before placement action."⟩
  policy ["grade five in an otherwise qualifying home program","initial standardized test submitted to the district",
    "composite exactly at the 13th percentile"]
  "The score lies on the retest side of the boundary. An initial low score by itself cannot trigger immediate placement under this rule. An evaluation by a qualified person follows a different procedure."

private def retestText := "The district allows a retest on an initial standardized composite score at or below the national 13th percentile."
def bRetest := retest "bvsd-retest" "school-0802490" ⟨bname,"Regulation JEG-R",boulder ++ "jeg-r",retestText⟩
def pRetest := retest "poudre-retest" "school-0803990" ⟨pname,"Policy IHBG § 5",poudre,retestText⟩
def vRetest := retest "vrain-retest" "school-0805370" ⟨vname,"Policy IHBG § 5",vrain,retestText⟩

def bHours := joint "bvsd-hours" "school-0802490" "Boulder Valley · home instruction time"
  "provide at least 172 days averaging four hours per day"
  ⟨"Colorado","C.R.S. § 22-33-104.5(3)(c)",title22,
    "The instruction minimum is 172 days averaging four instructional contact hours per day."⟩
  ⟨bname,"Regulation JEG-R",boulder ++ "jeg-r","The regulation uses the same day and average-hour figures."⟩
  ["qualifying nonpublic home program","172 days","688 instructional contact hours"]
  "The example meets both time requirements exactly. Spreading 688 hours over 173 days would fall below the four-hour average."

private def noticeSource : Source := ⟨"Colorado","C.R.S. § 22-33-104.5(3)(e)(I)–(III)",title22,
  "The notice exemption ends at six. A parent need not establish the program before seven. The statute separately addresses the end of the program and notice requirement."⟩

def pNotice := joint "poudre-notice" "school-0803990" "Poudre · notice at age six"
  "submit written notice for the planned program" noticeSource
  ⟨pname,"Policy IHBG § 1",poudre,"The notice paragraph applies from six to under sixteen."⟩
  ["child aged six","parent establishing a home program","notice to Poudre fourteen days in advance"]
  "The notice thresholds agree here. This notice test does not require the parent to start the program at six."

def vNotice : Comparison where
  id := "school-vrain-notice"
  title := "St. Vrain Valley · age six and the notice procedure"
  period := "Published scope · verify notice separately"
  jurisdictionIds := ["08","school-0805370"]
  higher := ⟨noticeSource,"submit written notice",.requires,⟨["age six","parent establishing a home program"],[]⟩⟩
  lower := ⟨⟨vname,"Policy IHBG introduction and § 1",vrain,
    "The procedures expressly address children who have attained seven and are below sixteen."⟩,
    "submit written notice",.requires,⟨["age seven to under sixteen"],[]⟩⟩
  scenario := ⟨["age six","parent establishing a home program"],["age seven to under sixteen"]⟩
  explanation := "The policy’s introductory age range misses the notice example at six. Silence in this procedure does not waive the statute or bar a parent from giving notice."

def bConsent : Comparison where
  id := "school-bvsd-consent"
  title := "Boulder Valley · consent for grade placement"
  period := "JEG-R revised June 2002 · placement practice unresolved"
  jurisdictionIds := ["08","school-0802490"]
  higher := ⟨⟨"Colorado","C.R.S. § 22-33-104.5(4)",title22,
   "Placement at the grade level deemed most appropriate requires parental or guardian consent."⟩,
   "place a returning student without parental consent",.prohibits,
   ⟨["return from home education","parent expressly withholds consent"],[]⟩⟩
  lower := ⟨⟨bname,"Regulation JEG-R",boulder ++ "jeg-r",
    "The principal determines the appropriate grade and may consider documentation and testing. The cited passage does not say consent may be disregarded."⟩,
   "place a returning student without parental consent",.requires,
   ⟨["return from home education","principal’s determination implemented despite refusal"],[]⟩⟩
  scenario := ⟨["return from home education","parent expressly withholds consent"],[]⟩
  explanation := "Choosing a proposed grade and obtaining parental consent can coexist. Implementation over an objection would raise a conflict, but the regulation does not establish such a practice. This case remains open."

def aligned := [bTruant,pTruant,vTruant,bRetest,pRetest,vRetest,bHours,pNotice]
def checks := aligned ++ [vNotice,bConsent]

theorem district_results : aligned.map Comparison.finding = List.replicate 8 .compatibleInScenario ∧
    vNotice.finding = .disjoint ∧ bConsent.finding = .needsReview := by decide

end ColoradoLaw.Education
