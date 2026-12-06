open Xynolog_protocol_schema

let v =
  Author.component "BrowseEnginesResult"
    (Author.schema
       ~description:
         "The knowledge base's engines: those its Inference document names, \
          and the jobs it has each used for"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "engines",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema ~ref_:(Author.ref Engine_entry.v) ())
                       () );
                 ]
               ~required:[ "engines" ] () );
         ]
       ~required:[ "response" ] ())
