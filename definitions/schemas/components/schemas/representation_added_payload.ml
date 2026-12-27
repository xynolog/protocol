open Xynolog_protocol_schema

let v =
  Author.component "RepresentationAddedPayload"
    (Author.schema
       ~description:"Payload for yield:representation-added domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ( "representation",
             Author.schema ~ref_:(Author.ref Representation.v) () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job an anchored text was added for, as its upload cited \
                  it. Absent where it cited none, and for any other file."
               () );
         ]
       ~required:[ "representation" ] ())
