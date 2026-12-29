import Xynolog.Lists
import Xynolog.Words

/-! What each event of a principal's stream changes. Every principal's adds to one state. -/

namespace Xynolog.Principal
open Lean (Json ToJson FromJson toJson fromJson?)

/-- `ProfilesProjection`. -/
structure Profiles where
  profiles : ByKey Profile
  deriving DecidableEq, ToJson

/-- What an event of the stream carries, by its type. -/
inductive Payload where
  | principalProfiled (p : PrincipalProfiledPayload)

def Payload.read : String → Json → Except String Payload
  | "principal:profiled", j => .principalProfiled <$> fromJson? j
  | type, _ => throw s!"no rule for {type}"

abbrev Event := Stored Payload

/-! The compiler refuses this file where what follows is not as it prints it. -/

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
