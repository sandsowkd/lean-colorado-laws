import ColoradoLaw.Catalog
import ColoradoLaw.References
open ColoradoLaw.References

def main : IO Unit := do
  let records ← ColoradoLaw.Catalog.load
  let mut statutes : Std.HashMap String (List Nat) := {}
  for n in [:records.size] do
    let some entry := records[n]? | throw (IO.userError "Missing source")
    if entry.authority == "C.R.S." then
      statutes := statutes.insert entry.citation (n :: statutes.getD entry.citation [])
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
