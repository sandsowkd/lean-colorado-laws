-- SHA-256: 09e1cd1a8f28a5fa1dcc9613e9cca0495e23cba58872ff9a296a82ce2b8ed834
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
