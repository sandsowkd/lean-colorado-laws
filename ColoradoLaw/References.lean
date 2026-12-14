import ColoradoLaw.Fragments
namespace ColoradoLaw.References
open ColoradoLaw.Fragments

/-- Direction of a narrowly recognized cross-reference. No rule wins on the
    strength of a textual match alone. Scope and legal effect are external inputs. -/
inductive Marker where
  | citation | subjectTo | exceptAsProvided | notwithstanding
  deriving Repr, DecidableEq

inductive Priority where
  | unresolved | citing | cited
  deriving Repr, DecidableEq

def reading : Marker → Priority
  | .citation => .unresolved
  | .subjectTo | .exceptAsProvided => .cited
  | .notwithstanding => .citing

def effective (marker : Marker) (confirmed : Bool) :=
  if confirmed then reading marker else .unresolved

/-- This is an override of the conflicting duty in this scenario only. -/
def compatible (x y : Fragment) (p : Priority) (xActive yActive : Bool) : Prop :=
  ∃ done, x.holds (xActive && !(yActive && decide (p = .cited))) done ∧
          y.holds (yActive && !(xActive && decide (p = .citing))) done

theorem conflict_survives_iff (x y : Fragment) (opp : opposite x y = true)
    (p : Priority) (a b : Bool) :
    (¬ compatible x y p a b) ↔ a = true ∧ b = true ∧ p = .unresolved := by
  unfold compatible
  rw [scope_condition _ _ opp]
  cases p <;> cases a <;> cases b <;> decide

theorem unconfirmed_preserves_both (x y : Fragment) (m : Marker) (a b : Bool) :
    compatible x y (effective m false) a b ↔ ∃ done, x.holds a done ∧ y.holds b done := by
  simp [compatible,effective]

inductive Target where
  | absent | single (id : Nat) | multiple
  deriving Repr, DecidableEq

def lookup : List Nat → Target
  | [] => .absent
  | [n] => .single n
  | _ => .multiple

theorem unique_target_iff (ids : List Nat) (n : Nat) : lookup ids = .single n ↔ ids = [n] := by
  cases ids with
  | nil => simp [lookup]
  | cons a tl => cases tl <;> simp [lookup]

def parseMarker : String → Option Marker
  | "cite" => some .citation
  | "except" => some .exceptAsProvided
  | "subject" => some .subjectTo
  | "despite" => some .notwithstanding
  | _ => none

def code : Priority → String
  | .unresolved => "-"
  | .cited => "target"
  | .citing => "source"

end ColoradoLaw.References
