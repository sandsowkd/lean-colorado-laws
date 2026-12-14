import ColoradoLaw.Published.ClauseCorpus
open ColoradoLaw.Fragments ColoradoLaw.Published.ClauseCorpus

/-- Compare every group of identical normalized actors and action phrases.
    Only export witnesses from two different publication records. -/
def main : IO Unit := do
  let .ok clauses := fragments | throw (IO.userError "Malformed input")
  let mut index : Std.HashMap (String × String) (List Nat) := {}
  let mut required := 0
  for i in [:clauses.size] do
    let some f := clauses[i]? | throw (IO.userError "Out of bounds")
    if f.force == .required then required := required + 1
    let key := (f.actor,f.action)
    let previous := index.getD key []
    for j in previous do
      let some other := clauses[j]? | throw (IO.userError "Out of bounds")
      if f.record != other.record && opposite f other then
        IO.println s!"{j}\t{i}"
    index := index.insert key (i :: previous)
  IO.eprintln s!"Parsed {clauses.size} fragments in Lean, {required} positive and {clauses.size - required} negative."
