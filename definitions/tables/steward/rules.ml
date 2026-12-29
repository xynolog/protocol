(* Lean writes this (lean/WriteRules.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_rules

let v =
  Author.table "steward" "rules" ~stamp
    {
      comment =
        "The rules by which the Steward asks for jobs (STEWARD.md § The \
         rules). A rule is an implication and what makes its conclusion so: \
         wherever `where` is so, `holds` must be, and where it is not, `make` \
         is asked for. Each is whole, and knows of no other. Its words are \
         those of definitions/tables/steward/words.ml. STEWARD.md shows each \
         rule as it is printed from here, and the compiler refuses a page that \
         shows it otherwise. The Steward carries out what is here and knows no \
         rule by its name.";
      rules =
        [
          {
            name = "resource-text";
            where =
              [
                { not = None; word = Resource; of_ = [ "r" ] };
                { not = Some (); word = Archived; of_ = [ "r" ] };
                { not = None; word = Content; of_ = [ "r"; "c" ] };
                { not = None; word = Textual; of_ = [ "c" ] };
              ];
            holds = { word = Text; of_ = [ "r"; "c" ] };
            make =
              {
                job_type = Yield;
                yields = Some Anchored_text;
                of_ = [ "r"; "c" ];
              };
            for_ = { of_ = [ "r" ] };
            retry = { count = 3; every_ms = 86400000 };
          };
        ];
      pause_after_count = 3;
    }
