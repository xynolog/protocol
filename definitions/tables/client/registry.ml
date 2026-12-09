open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_registry

let v =
  Author.table "client" "registry" ~stamp
    {
      comment =
        "What a registry of knowledge bases hands its caller, and is handed, \
         in memory: what a completed sign-in learned, what the person believed \
         they were signing in to, what the sign-in landed on, who a knowledge \
         base at an address says it is, what reading the active knowledge base \
         against its entry concluded, what checking an open resource \
         concluded, and what the credential stored for a knowledge base says. \
         None of it is stored or sent: what a registry keeps is \
         definitions/tables/session/stored.ml's. Every SDK hands its caller \
         the same records, told apart the same way, with the same members. WHO \
         HOLDS IT. The consumer-owned generator writes each type from this \
         table for every SDK it has a writer of them for. An SDK that states \
         one by hand is held to this table by nothing: no check reads its \
         members, values or branches. READING IT. `types` maps each type's \
         name, as definitions/tables/client/surface.ml's row names it, to its \
         schema, which a type another type refers to names by its `$id` \
         (Expected, KbReadKind and TabVerdict, written in \
         definitions/schemas/client/). A record's members are its properties, \
         each spelled as its language spells a field; one it does not require \
         is none when absent. An enum's values are its spellings. A union (a \
         `oneOf` with a `discriminator`) is told apart by the member its \
         discriminator names, which in each branch is one value of the enum it \
         refers to, and each branch states its own members. How an SDK holds a \
         union is its language's idiom: TypeScript a union of records; Rust an \
         enum whose variants, named by the values, carry the other members; \
         the others one record whose tag is the enum, with every branch's \
         other members, each none where its branch has none.";
      types =
        [
          ( "ConnectionIdentity",
            Author.schema ~title:"ConnectionIdentity"
              ~description:
                "Who the knowledge base at an address says it is, asked with a \
                 token just issued, before any entry is made for it."
              ~type_:[ Object ]
              ~properties:
                [
                  ( "did",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Kb_did.v)
                      ~description:"The did it reports for itself." () );
                  ( "description",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Kb_description.v)
                      ~description:"What it says of itself." () );
                ]
              ~required:[ "did"; "description" ]
              ~additional_properties:(Boolean_schema false) () );
          ( "SignedIn",
            Author.schema ~title:"SignedIn"
              ~description:
                "What a completed sign-in learned, as a registry is handed it \
                 to record: where it was, who the knowledge base there says it \
                 is, the tokens, and what the person believed they were \
                 signing in to."
              ~type_:[ Object ]
              ~properties:
                [
                  ( "endpoint",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Kb_endpoint.v)
                      ~description:"Where the sign-in was." () );
                  ( "description",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Kb_description.v)
                      ~description:
                        "What the knowledge base said of itself, asked with \
                         the new token."
                      () );
                  ( "session",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Stored_session.v)
                      ~description:"The tokens, as a registry keeps them." () );
                  ( "kbId",
                    Author.schema
                      ~description:
                        "The registered knowledge base the person signed in to \
                         again. Absent when it is none."
                      ~type_:[ String ] () );
                  ( "expectedDid",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Kb_did.v)
                      ~description:
                        "The did of what the person believed they clicked. \
                         Absent when they named nothing."
                      () );
                  ( "expectedName",
                    Author.schema
                      ~description:
                        "The name of what the person believed they clicked. \
                         Absent when they named nothing."
                      ~type_:[ String ] () );
                ]
              ~required:[ "endpoint"; "description"; "session" ]
              ~additional_properties:(Boolean_schema false) () );
          ( "Expected",
            Author.schema ~ref_:(Author.ref Definitions_schemas.Expected.v) ()
          );
          ( "SignInOutcome",
            Author.schema ~title:"SignInOutcome"
              ~description:
                "The entry a sign-in landed on, and what the person believed, \
                 so a host can set the two against each other and say when \
                 they differ. The sign-in stands either way: the knowledge \
                 base that answered is the one reached."
              ~type_:[ Object ]
              ~properties:
                [
                  ( "kb",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Knowledge_base.v)
                      ~description:
                        "The entry the sign-in made or signed in to again."
                      () );
                  ( "expected",
                    Author.schema
                      ~ref_:(Author.ref Definitions_schemas.Expected.v)
                      ~description:
                        "What the person believed they were signing in to. \
                         Absent when they named nothing."
                      () );
                ]
              ~required:[ "kb" ] ~additional_properties:(Boolean_schema false)
              () );
          ( "KbReadKind",
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Kb_read_kind.v)
              () );
          ( "KbReadVerdict",
            Author.schema ~title:"KbReadVerdict"
              ~description:
                "What a knowledge base said when it was asked to describe \
                 itself, read against the entry it was asked as."
              ~one_of:
                [
                  Author.schema
                    ~description:
                      "It answered as that entry, and its name and branch are \
                       on the entry now."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "kind",
                          Author.schema
                            ~enum:[ String_literal "recorded" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Kb_read_kind.v)
                                  ();
                              ]
                            () );
                      ]
                    ~required:[ "kind" ]
                    ~additional_properties:(Boolean_schema false) ();
                  Author.schema
                    ~description:
                      "A different knowledge base answered. Its did and the \
                       name it gave itself are here and nowhere else: the \
                       entry is as it was."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "kind",
                          Author.schema
                            ~enum:[ String_literal "conflict" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Kb_read_kind.v)
                                  ();
                              ]
                            () );
                        ( "observedDid",
                          Author.schema
                            ~ref_:(Author.ref Definitions_schemas.Kb_did.v)
                            ~description:
                              "The did the knowledge base that answered \
                               reported."
                            () );
                        ( "observedName",
                          Author.schema
                            ~description:
                              "The name the knowledge base that answered gave \
                               itself."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "kind"; "observedDid"; "observedName" ]
                    ~additional_properties:(Boolean_schema false) ();
                  Author.schema
                    ~description:
                      "It did not answer, or could not say who it is. Evidence \
                       of nothing."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "kind",
                          Author.schema
                            ~enum:[ String_literal "no-verdict" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Kb_read_kind.v)
                                  ();
                              ]
                            () );
                      ]
                    ~required:[ "kind" ]
                    ~additional_properties:(Boolean_schema false) ();
                ]
              ~discriminator:(Author.discriminator "kind")
              () );
          ( "TabVerdict",
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Tab_verdict.v)
              () );
          ( "TabCheck",
            Author.schema ~title:"TabCheck"
              ~description:
                "What checking one open resource against its knowledge base \
                 concluded. `gone` is the only verdict that closes it, and it \
                 means the knowledge base said the resource does not exist, \
                 not that the check failed: a failed transport, a timeout and \
                 a peer that is down are each `unknown`, and an unknown \
                 resource stays open."
              ~one_of:
                [
                  Author.schema
                    ~description:
                      "The knowledge base said the resource does not exist."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "verdict",
                          Author.schema ~enum:[ String_literal "gone" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Tab_verdict.v)
                                  ();
                              ]
                            () );
                      ]
                    ~required:[ "verdict" ]
                    ~additional_properties:(Boolean_schema false) ();
                  Author.schema
                    ~description:
                      "The knowledge base has the resource, and said what it \
                       is called now."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "verdict",
                          Author.schema ~enum:[ String_literal "ready" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Tab_verdict.v)
                                  ();
                              ]
                            () );
                        ( "name",
                          Author.schema
                            ~description:
                              "The name the knowledge base gave the resource."
                            ~type_:[ String ] () );
                        ( "mediaType",
                          Author.schema
                            ~description:
                              "The media type of its primary representation. \
                               Absent when it said none."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "verdict"; "name" ]
                    ~additional_properties:(Boolean_schema false) ();
                  Author.schema ~description:"The check found out nothing."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "verdict",
                          Author.schema
                            ~enum:[ String_literal "unknown" ]
                            ~all_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref
                                       Definitions_schemas.Tab_verdict.v)
                                  ();
                              ]
                            () );
                      ]
                    ~required:[ "verdict" ]
                    ~additional_properties:(Boolean_schema false) ();
                ]
              ~discriminator:(Author.discriminator "verdict")
              () );
          ( "KbSessionStatus",
            Author.schema ~title:"KbSessionStatus"
              ~description:
                "What the credential stored for a knowledge base says, read \
                 without asking anyone: `authenticated`, a token is stored and \
                 has not expired; `expired`, a token is stored and has \
                 expired; `signed-out`, nothing is stored."
              ~type_:[ String ]
              ~enum:
                [
                  String_literal "authenticated";
                  String_literal "expired";
                  String_literal "signed-out";
                ]
              () );
        ];
    }
