open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_words

let v =
  Author.table "steward" "words" ~stamp
    {
      comment =
        "The words a rule of the Steward's may use, and what each says \
         (STEWARD.md § The words). The list is closed: a rule made of these \
         words is no code, and a new word is a change of Protocol, with cases \
         in definitions/tables/steward/rule_cases.ml. A resource is one the \
         record has. A content is what a file holds: its bytes, by their \
         checksum, and the media type they are read as, which is taken without \
         its parameters and in lower case, since the record has it as it was \
         given.";
      predicates =
        [
          {
            word = Resource;
            of_ = [ Resource ];
            means = "The record has the resource r.";
            made_by = None;
          };
          {
            word = Archived;
            of_ = [ Resource ];
            means = "r is archived.";
            made_by = None;
          };
          {
            word = Content;
            of_ = [ Resource; Content ];
            means =
              "c is what r's display holds now. A resource with no display has \
               none.";
            made_by = None;
          };
          {
            word = Textual;
            of_ = [ Content ];
            means =
              "A file of c's media type has a text: its `textSource` in \
               definitions/tables/media_types/registry.ml is `decode` or \
               `derived`. A `text/` type that has no row there is decoded, and \
               any other that has none has no text.";
            made_by = None;
          };
          {
            word = Text;
            of_ = [ Resource; Content ];
            means =
              "r has the text of c. Where the `textSource` of c's media type \
               is `decode`, c is its own text. Where it is `derived`, r has an \
               anchored text whose `contentChecksum` is c's, whoever added it \
               and with whatever it was read. A decline is one: it says why \
               there are no words.";
            made_by = Some { job_type = Yield; yields = Some Anchored_text };
          };
        ];
      people =
        [
          {
            of_ = [ Resource ];
            means =
              "Whoever is behind r: the `creator` of the first event of its \
               log, its `yield:created` or its `yield:cloned`.";
          };
        ];
    }
