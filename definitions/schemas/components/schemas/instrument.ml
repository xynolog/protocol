open Xynolog_protocol_schema

(* The names a credential goes by, each a member's whole name in this case. A
   setting may have none of them, and a bus log masks the value of a member
   that has one (definitions/tables/bus/log_cases.ml). *)
let credential_names =
  [
    "token";
    "cloneToken";
    "accessToken";
    "access_token";
    "refreshToken";
    "refresh_token";
    "apiKey";
    "api_key";
    "clientSecret";
    "client_secret";
    "secret";
    "password";
    "authorization";
    "Authorization";
    "x-api-key";
    "x-goog-api-key";
  ]

(* The most code points a text of an Instrument has, a setting's among them. *)
let longest = 256

let text description =
  Author.schema
    ~description:
      (Printf.sprintf "%s At most %d code points." description longest)
    ~type_:[ String ] ~min_length:1 ~max_length:longest ()

let v =
  Author.component "Instrument"
    (Author.schema
       ~description:
         "One thing an act was done with: a model, a text extractor, an \
          application, a pen. It is what the one who acted says, recorded as \
          theirs and not checked. Who acted is never said here: that is the \
          event's `userId`, which the gateway verified."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             text
               "What the thing is called. A model's is the identifier its \
                provider gives it (e.g. gemma2:27b, claude-sonnet-5)." );
           ( "provider",
             text
               "Who serves the thing, where somebody does (e.g. ollama, \
                anthropic)." );
           ("version", text "Which version of the thing it was.");
           ( "settings",
             Author.schema
               ~description:
                 (Printf.sprintf
                    "How the thing was set (e.g. temperature, maxTokens): at \
                     most 64 settings, by names of the writer's choosing of at \
                     most 64 code points, each a number, true or false, or a \
                     text of at most %d code points. A name a credential goes \
                     by is refused; a credential under any other name is \
                     recorded as any setting is."
                    longest)
               ~type_:[ Object ]
               ~property_names:
                 (Author.schema ~type_:[ String ] ~max_length:64 ())
               ~all_of:
                 (List.map
                    (fun name ->
                      Author.schema
                        ~not_:(Author.schema ~required:[ name ] ())
                        ())
                    credential_names)
               ~min_properties:1 ~max_properties:64
               ~additional_properties:
                 (Author.schema
                    ~any_of:
                      [
                        Author.schema ~type_:[ Number ] ();
                        Author.schema ~type_:[ Boolean ] ();
                        Author.schema ~type_:[ String ] ~max_length:longest ();
                      ]
                    ())
               () );
         ]
       ~required:[ "name" ] ~additional_properties:(Boolean_schema false) ())

(* The member that says what an act was done with, wherever it stands:
   [description] says of what act, and who states it. *)
let member description =
  ( "instrument",
    Author.schema ~description ~type_:[ Array ]
      ~items:(Author.schema ~ref_:(Author.ref v) ())
      ~min_items:1 ~max_items:16 () )

(* The member on a command, whose emitter states it. *)
let on_command =
  member
    "What the emitter does this with, each thing by its name, when they say: a \
     model, an application, a pen. The knowledge base records it on each event \
     this command appends, beside the emitter's DID, as their own word. Unlike \
     `_userId`, which the gateway sets, nothing checks it."
