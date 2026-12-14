-- SHA-256: 9688e82abadc16f6cb7675d91697bb249c412a0fdd7d8fa6e0706ac02ef08293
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
