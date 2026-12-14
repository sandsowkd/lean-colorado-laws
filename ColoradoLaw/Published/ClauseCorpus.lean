-- SHA-256: bce3e0ad6527a60df4beeda5939494c7f063d73044f33ae331a770c1f5889308
import ColoradoLaw.Fragments

namespace ColoradoLaw.Published.ClauseCorpus

open ColoradoLaw.Fragments

/-- The complete lexical extraction, including unmatched clauses.
    Row identifiers refer to sources/records.tsv. -/
def raw : String := include_str "../../sources/clauses.tsv"

def fragments : Except String (Array Fragment) := do
  let mut result := #[]
  for line in raw.splitOn "\n" do
    if line.isEmpty then continue
    let some value := decode line | throw s!"Invalid fragment at row {result.size + 1}"
    result := result.push value
  return result

end ColoradoLaw.Published.ClauseCorpus
