import Printed.Events
import Xynolog.Words

/-! What each event of a principal's stream changes. Every principal's adds to one state. -/

namespace Xynolog.Principal

/-- `ProfilesProjection`. -/
structure Profiles where
  profiles : ByKey Profile
  deriving DecidableEq, Lean.ToJson

/-! ARCHIVIST.md shows what follows, as it is here. -/

def changeProfiles (k : Profiles) (e : Event) : Profiles :=
  match e.payload with
  | .principalProfiled p =>
    let added : Profile := {
      name := p.name
      since := e.timestamp }
    { k with profiles := k.profiles.insert e.userId added }

def profilesState (log : List Event) : Profiles :=
  log.foldl changeProfiles { profiles := {} }

end Xynolog.Principal
