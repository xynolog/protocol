open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_rule_cases

let ada = "did:web:record.example:users:ada"
let ben = "did:web:record.example:agents:ben"

(* The checksums of two files' bytes. *)
let first = String.make 64 'a'
let second = String.make 64 'b'

let resource ?(archived = false) ?(creator = ada) ?(texts = []) ?display
    resource_id =
  { resource_id; archived; creator; display; texts }

let file media_type checksum = { media_type; checksum }
let pdf = file "application/pdf"

(* The job for the text of the PDF [resource_id], whose bytes are those of
   [checksum]. *)
let lacks ?(requester = ada) rule resource_id checksum =
  {
    rule;
    requester;
    content_checksum = checksum;
    job =
      `Assoc
        [
          ("jobType", `String "yield");
          ("resourceId", `String resource_id);
          ( "params",
            `Assoc
              [
                ("yields", `String "anchored-text");
                ("mediaType", `String "application/pdf");
              ] );
        ];
  }

let v =
  Author.table "steward" "rule-cases" ~stamp
    {
      comment =
        "Which jobs a record lacks, by rules, as every Steward must answer it \
         (STEWARD.md § The rules). A Steward runs every case with all the \
         rules at once, those of definitions/tables/steward/rules.ml and those \
         here, and fails on a difference. The rules here are nobody's, and so \
         are the words that are defined here: they hold a Steward to carrying \
         out what a rule and its words say, and not the ones it was built \
         with. The one rule here is about what that one leaves out, and has \
         other numbers. Its parts are in another order, and its variables have \
         other names, which both say nothing. What a definition calls its \
         variables is its own: `read` is of `b` and `x`, and the rule says it \
         of `x` and `b`. Whether what is lacking is asked for, or waited for, \
         is definitions/tables/steward/look_cases.ml's.";
      definitions =
        [
          {
            word = "silent";
            of_ = [ "c"; "r" ];
            ways =
              [
                {
                  name = "neither";
                  where =
                    [
                      { not = Some (); word = "textual"; of_ = [ "c" ] };
                      { not = None; word = "content"; of_ = [ "r"; "c" ] };
                    ];
                };
              ];
          };
          {
            word = "read";
            of_ = [ "b"; "x" ];
            ways =
              [
                {
                  name = "as-it-is";
                  where =
                    [
                      { not = None; word = "decoded"; of_ = [ "x" ] };
                      { not = None; word = "content"; of_ = [ "b"; "x" ] };
                    ];
                };
                {
                  name = "by-somebody";
                  where =
                    [ { not = None; word = "anchored"; of_ = [ "b"; "x" ] } ];
                };
              ];
          };
        ];
      rules =
        [
          {
            name = "archived-text";
            where =
              [
                { not = Some (); word = "silent"; of_ = [ "b"; "x" ] };
                { not = None; word = "content"; of_ = [ "x"; "b" ] };
                { not = None; word = "archived"; of_ = [ "x" ] };
                { not = None; word = "resource"; of_ = [ "x" ] };
              ];
            holds = { word = "read"; of_ = [ "x"; "b" ] };
            make =
              {
                job_type = Yield;
                yields = Some Anchored_text;
                of_ = [ "x"; "b" ];
              };
            for_ = { of_ = [ "x" ] };
            retry = { count = 2; every_ms = 3600000 };
          };
        ];
      cases =
        [
          { why = "a record with nothing in it"; record = []; lacks = [] };
          {
            why = "a PDF with no text";
            record = [ resource "res-1" ~display:(pdf first) ];
            lacks = [ lacks "resource-text" "res-1" first ];
          };
          {
            why =
              "one whose type is recorded in capitals and with a parameter: \
               the job is for the type alone";
            record =
              [
                resource "res-1"
                  ~display:(file "Application/PDF; version=1.7" first);
              ];
            lacks = [ lacks "resource-text" "res-1" first ];
          };
          {
            why = "a PDF with its text, or a decline";
            record = [ resource "res-1" ~display:(pdf first) ~texts:[ first ] ];
            lacks = [];
          };
          {
            why = "a PDF with the text of bytes it had before";
            record = [ resource "res-1" ~display:(pdf second) ~texts:[ first ] ];
            lacks = [ lacks "resource-text" "res-1" second ];
          };
          {
            why = "a file that is its own text";
            record = [ resource "res-1" ~display:(file "text/markdown" first) ];
            lacks = [];
          };
          {
            why = "a file that has no text";
            record = [ resource "res-1" ~display:(file "image/png" first) ];
            lacks = [];
          };
          {
            why = "a file of a `text/` type that has no row: it is its own text";
            record = [ resource "res-1" ~display:(file "text/x-other" first) ];
            lacks = [];
          };
          {
            why = "a file of any other type that has no row";
            record =
              [ resource "res-1" ~display:(file "application/x-other" first) ];
            lacks = [];
          };
          {
            why = "a resource with no display";
            record = [ resource "res-1" ];
            lacks = [];
          };
          {
            why = "an archived PDF with no text: it is the other rule's";
            record = [ resource "res-1" ~display:(pdf first) ~archived:true ];
            lacks = [ lacks "archived-text" "res-1" first ];
          };
          {
            why = "an archived file that has no text";
            record =
              [
                resource "res-1" ~display:(file "image/png" first)
                  ~archived:true;
              ];
            lacks = [];
          };
          {
            why = "an archived file that is its own text";
            record =
              [
                resource "res-1"
                  ~display:(file "text/markdown" first)
                  ~archived:true;
              ];
            lacks = [];
          };
          {
            why = "an archived PDF with its text";
            record =
              [
                resource "res-1" ~display:(pdf first) ~archived:true
                  ~texts:[ first ];
              ];
            lacks = [];
          };
          {
            why =
              "several, some of the same bytes: each lacks its own, for \
               whoever is behind it, and by the rule that is about it";
            record =
              [
                resource "res-1" ~display:(pdf first);
                resource "res-2" ~display:(pdf first) ~creator:ben;
                resource "res-3" ~display:(pdf first) ~texts:[ first ];
                resource "res-4" ~display:(pdf second) ~creator:ben
                  ~archived:true;
              ];
            lacks =
              [
                lacks "resource-text" "res-1" first;
                lacks "resource-text" "res-2" first ~requester:ben;
                lacks "archived-text" "res-4" second ~requester:ben;
              ];
          };
        ];
    }
