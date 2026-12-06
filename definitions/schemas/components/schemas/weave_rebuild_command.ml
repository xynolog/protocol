open Xynolog_protocol_schema

let v =
  Author.component "WeaveRebuildCommand"
    (Author.schema
       ~description:
         "Bus command to rebuild the graph projection from the event log — the \
          whole graph when resourceId is absent, one resource when present. \
          Served by the Weaver; replaces direct rebuild access, which does not \
          survive the Weaver's container split."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "When present, rebuild only this resource; otherwise clear \
                  and rebuild the entire graph."
               () );
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
         ]
       ())
