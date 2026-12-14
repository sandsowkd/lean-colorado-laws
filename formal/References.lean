import ColoradoLaw.References
open ColoradoLaw.References

def main : IO Unit := do
  let records ← IO.FS.lines "sources/records.tsv"
  let mut statutes : Std.HashMap String (List Nat) := {}
  for n in [:records.size] do
    let [id, authority, cite, _] := records[n]!.splitOn "\t" | throw (IO.userError "Invalid source record")
    if id.toNat? != some n then throw (IO.userError "Nonconsecutive id")
    if authority == "C.R.S." then
      statutes := statutes.insert cite (n :: statutes.getD cite [])
  let links ← IO.FS.lines "sources/references.tsv"
  for n in [:links.size] do
    let [source, dest, rel, pos] := links[n]!.splitOn "\t" | throw (IO.userError "Invalid reference")
    let some id := source.toNat? | throw (IO.userError "Invalid id")
    if id >= records.size || pos.toNat?.isNone then throw (IO.userError "Invalid location")
    let some marker := parseMarker rel | throw (IO.userError "Unknown reference")
    let result := match lookup (statutes.getD dest []) with
      | .absent => "?"
      | .multiple => "+"
      | .single k => toString k
    IO.println s!"{n}\t{result}\t{code (reading marker)}"
