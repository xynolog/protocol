open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ClaimRefusal"
    (Author.schema ~title:"ClaimRefusal"
       ~description:
         "A claim refused for a reason other than that nothing is pending, \
          which is no fault: what a worker's claims say on `refused` \
          (contract/WORKER-CONTRACT.md § Claiming). A `bus.not-registered` is \
          none of these either: the client registers its workers again, and \
          claims again."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema
               ~description:
                 "The bus code the reply was read as, or null when the refusal \
                  was the worker's own: a reply its schema does not allow. \
                  Never a code the reply did not state, and never \
                  `bus.none-pending`."
               ~type_:[ String; Null ] ~codes:[ "busRequest" ] () );
           ( "message",
             Author.schema ~description:"What the refusal said."
               ~type_:[ String ] () );
         ]
       ~required:[ "code"; "message" ]
       ~additional_properties:(Boolean_schema false) ())
