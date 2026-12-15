import ColoradoLaw.Published.ClauseCorpus
import ColoradoLaw.JointDuties
open ColoradoLaw.Fragments ColoradoLaw.Published.ClauseCorpus ColoradoLaw.JointDuties

/-- Compare occurrences even when the same record contains both. Revisit
    every row against the least plan for the purely lexical interpretation
    in which every row is active. A failed row must have a witness. -/
def main : IO Unit := do
  let .ok clauses := fragments | throw (IO.userError "Malformed input")
  let mut index : Std.HashMap Key (List Nat) := {}
  let mut demands : Std.HashSet Key := {}
  let mut failures : Std.HashSet Nat := {}
  let mut required := 0
  for i in [:clauses.size] do
    let some f := clauses[i]? | throw (IO.userError "Out of bounds")
    if f.force == .required then
      required := required + 1
      demands := demands.insert (key f)
    let previous := index.getD (key f) []
    for j in previous do
      let some other := clauses[j]? | throw (IO.userError "Out of bounds")
      if opposite f other then
        IO.println s!"{j}\t{i}"
        failures := failures.insert (if f.force == .required then j else i)
    index := index.insert (key f) (i :: previous)
  let mut flagged := 0
  for i in [:clauses.size] do
    let some f := clauses[i]? | throw (IO.userError "Out of bounds")
    let unmet := demands.contains (key f) != (f.force == .required)
    if unmet != failures.contains i then throw (IO.userError s!"Inconsistent witness set for {i}")
    if unmet then flagged := flagged + 1
  IO.println s!"summary\t{index.size}\t{demands.size}\t{flagged}"
  IO.eprintln s!"Parsed {clauses.size} fragments in Lean, {required} positive and {clauses.size - required} negative."
