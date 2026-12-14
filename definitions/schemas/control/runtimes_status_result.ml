open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RuntimesStatusResult"
    (Author.schema ~title:"RuntimesStatusResult"
       ~description:
         "The container runtimes the launcher drives, whether each answers, \
          and which one a start that names none would use."
       ~type_:[ Object ]
       ~properties:
         [
           ( "runtimes",
             Author.schema
               ~description:
                 "Each container runtime it drives, in the order it prefers \
                  them: whether this machine has it, and whether it answers."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Runtime_state.v) ())
               () );
           ( "preference",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The machine's saved choice: xynolog settings runtime. Absent \
                  when none is saved."
               () );
           ( "chosen",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The runtime a start that names none uses for a knowledge \
                  base whose record names none, and for a service several \
                  knowledge bases share when no knowledge base's start starts \
                  it: the preference, else the first of runtimes this machine \
                  has. Absent when there is none."
               () );
         ]
       ~required:[ "runtimes" ] ~additional_properties:(Boolean_schema false) ())
