open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "Fault"
    (Author.schema ~title:"Fault"
       ~description:
         "The first fault a value has as its schema allows: where it is, and \
          why (contract/TRANSPORT-CONTRACT.md § Identity). What a refusal of a \
          frame, a payload or an answer names."
       ~type_:[ Object ]
       ~properties:
         [
           ( "member",
             Author.schema
               ~description:
                 "The way from the value to its first fault: the names of the \
                  members it is within, and its own, joined by dots; empty for \
                  the value itself."
               ~type_:[ String ] ~pattern:"^([A-Za-z]+(\\.[A-Za-z]+)*)?$" () );
           ( "reason",
             Author.schema
               ~ref_:(Author.ref Frame_refusal_reason.v)
               ~description:"Why it is at fault." () );
         ]
       ~required:[ "member"; "reason" ]
       ~additional_properties:(Boolean_schema false) ())
