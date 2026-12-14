-- SHA-256: 85c0888cf7b435a583bda730c5183afd70769e0e99b9e949e1b08af4b1b00137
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
