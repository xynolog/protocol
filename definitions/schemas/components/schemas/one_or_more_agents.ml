open Xynolog_protocol_schema

let v =
  Author.component "OneOrMoreAgents"
    (Author.schema
       ~description:
         "One Agent, or a non-empty list of them: the parties PROV-O and the \
          Web Annotation model let a resource or an annotation name in one \
          place, as one agent or several."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Agent.v) ();
           Author.schema ~type_:[ Array ]
             ~items:(Author.schema ~ref_:(Author.ref Agent.v) ())
             ~min_items:1 ();
         ]
       ())
