import Lean

/-! What members a structure has, as a value: Check.lean holds them to its schema's. -/

namespace Xynolog
open Lean Elab Term

/-- Of each structure named: its name, each of its members, and whether that one may be absent. -/
elab "members_of% " "[" names:ident,* "]" : term => do
  let environment ← getEnv
  let structures ← names.getElems.mapM fun name => do
    let structureName ← realizeGlobalConstNoOverloadWithInfo name
    let members ← (getStructureFields environment structureName).mapM fun member => do
      let some projection := environment.find? (structureName ++ member)
        | throwErrorAt name "{structureName} has no projection {member}"
      let absent := projection.type.bindingBody!.isAppOf ``Option
      `(($(quote member.getString!), $(quote absent)))
    `(($(quote structureName.getString!), [$members,*]))
  elabTerm (← `([$structures,*])) none

end Xynolog
