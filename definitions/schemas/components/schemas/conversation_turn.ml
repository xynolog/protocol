open Xynolog_protocol_schema

let v =
  Author.component "ConversationTurn"
    (Author.schema
       ~description:"A turn of a conversation, as its log recorded it."
       ~type_:[ Object ]
       ~properties:
         [
           ("turnId", Author.schema ~ref_:(Author.ref Turn_id.v) ());
           Turn_added_payload.prior_turn;
           Turn_added_payload.message;
           Turn_added_payload.run;
           ( "by",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:"Who added the turn: the event's `userId`." () );
           Instrument.member
             "What they added it with, by their own account. Absent when they \
              said nothing.";
           ( "added",
             Author.schema ~description:"When the turn was recorded."
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "turnId"; "message"; "by"; "added" ]
       ~additional_properties:(Boolean_schema false) ())
