open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_words

let v =
  Author.table "steward" "words" ~stamp
    {
      comment =
        "The facts: what a Steward reads, and what each says (STEWARD.md § The \
         words). Any other word of a rule's is defined, of these, in \
         definitions/tables/steward/rules.ml. This list is closed: a new rule \
         of these, and a new definition, is no code, and a new fact is a \
         change of Protocol, with cases in \
         definitions/tables/steward/rule_cases.ml. A resource is one the \
         record has. A content is what a file holds: its bytes, by their \
         checksum, and the media type they are read as, which is taken without \
         its parameters and in lower case, since the record has it as it was \
         given.";
      facts =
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
            word = Decoded;
            of_ = [ Content ];
            means =
              "A file of c's media type is its own text: its `textSource` in \
               definitions/tables/media_types/registry.ml is `decode`, or it \
               is a `text/` type that has no row there.";
            made_by = None;
          };
          {
            word = Derived;
            of_ = [ Content ];
            means =
              "The text of a file of c's media type has to be read out of it: \
               its `textSource` there is `derived`.";
            made_by = None;
          };
          {
            word = Anchored;
            of_ = [ Resource; Content ];
            means =
              "r has an anchored text whose `contentChecksum` is c's, whoever \
               added it and with whatever it was read. A decline is one: it \
               says why there are no words.";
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
