open Xynolog_protocol_schema

let v =
  Author.component "LimitRefusal"
    (Author.schema
       ~description:
         "An ErrorResponse that names, in `code`, the limit the request met."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Error_response.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "code",
                   Author.schema
                     ~description:
                       "`streams`: the principal already holds as many streams \
                        as its coefficient of \
                        `x-xynolog-limits.streamsPerPrincipal` allows. \
                        `emit-rate`: the principal's emits have used its \
                        bucket, whose rate and burst are its coefficient of \
                        `x-xynolog-limits.emitsPerPrincipal`, per gateway \
                        process. `unanswered-requests`: the client already \
                        awaits as many replies as \
                        `BusSubscribeRequest.pendingReplies` may name. \
                        `capacity`: the gateway holds as many queued bytes as \
                        it can. `refusal-rate`: the request's credential was \
                        refused, and the requests its holder has had refused \
                        have used their allowance; it answers only a request \
                        whose token has already failed verification, so it \
                        says what a 401 says, and a client that can renew its \
                        token renews it and sends the request again rather \
                        than waiting (contract/TRANSPORT-CONTRACT.md § A \
                        refused credential)."
                     ~type_:[ String ]
                     ~enum:
                       [
                         String_literal "streams";
                         String_literal "emit-rate";
                         String_literal "unanswered-requests";
                         String_literal "capacity";
                         String_literal "refusal-rate";
                       ]
                     () );
               ]
             ~required:[ "code" ] ();
         ]
       ())
