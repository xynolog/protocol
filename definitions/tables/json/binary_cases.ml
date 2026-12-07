open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Json_binary_cases

let v =
  Author.table "json" "binary-cases" ~stamp
    {
      comment =
        "The text a `Binary` member (`format: binary`, \
         definitions/schemas/components/schemas/binary.ml) is held as in JSON, \
         which every implementation reads and writes alike. THE RULE. A \
         `Binary` is the base64 of its bytes as RFC 4648 section 4 states it: \
         the standard alphabet (`A` to `Z`, `a` to `z`, `0` to `9`, `+` and \
         `/`), padded with `=` to a whole four characters, the bits a padded \
         last four leaves unused zero, and nothing else, no line break and no \
         white space. A reader reads such a text as the bytes it is, and \
         refuses any other text as malformed: a character of the URL-safe \
         alphabet (`-` or `_`), a text not a whole four, unpadded or padded \
         short, a pad before the last four, and a last four whose unused bits \
         are not zero. A writer writes bytes as exactly that text, so each run \
         of bytes has one text and each text one run of bytes. Every SDK holds \
         a `Binary` as its language's own bytes, and reads and writes it so. A \
         case's `bytes` are in hexadecimal, two digits to a byte in lower case \
         with a space between bytes; a case whose `bytes` is null is a text \
         refused. A case with bytes is both directions: its text is read as \
         its bytes, and its bytes are written as its text.";
      cases =
        [
          { why = "no bytes are the empty text"; text = ""; bytes = Some "" };
          {
            why =
              "one byte is two characters and two pads: the last four's unused \
               bits are zero";
            text = "YQ==";
            bytes = Some "61";
          };
          {
            why = "two bytes are three characters and one pad";
            text = "YWI=";
            bytes = Some "61 62";
          };
          {
            why = "three bytes are four characters and no pad";
            text = "YWJj";
            bytes = Some "61 62 63";
          };
          {
            why =
              "a byte that is no UTF-8 text, 0xFF, is the standard alphabet's \
               `/` and its bits";
            text = "/w==";
            bytes = Some "ff";
          };
          {
            why =
              "both of the standard alphabet's last two characters, `+` and \
               `/`, stand for their values 62 and 63";
            text = "+/8=";
            bytes = Some "fb ff";
          };
          {
            why =
              "every value of a byte's range round trips: the lowest, the \
               highest and those beside them";
            text = "AAEC/f7/";
            bytes = Some "00 01 02 fd fe ff";
          };
          {
            why =
              "the URL-safe alphabet's `_` is no character of the standard \
               one, though it stands for 63 there";
            text = "_w==";
            bytes = None;
          };
          {
            why =
              "the URL-safe alphabet's `-` is no character of the standard \
               one, though it stands for 62 there";
            text = "-_8=";
            bytes = None;
          };
          {
            why = "a text unpadded is not a whole four";
            text = "/w";
            bytes = None;
          };
          {
            why =
              "a text unpadded is not a whole four, though it would read as \
               one byte";
            text = "YQ";
            bytes = None;
          };
          {
            why = "a text padded short is not a whole four";
            text = "YQ=";
            bytes = None;
          };
          {
            why =
              "a last four whose unused bits are not zero is not the text its \
               byte is written as";
            text = "YR==";
            bytes = None;
          };
          {
            why = "a pad within the text ends it before its last four";
            text = "YQ==YQ==";
            bytes = None;
          };
          {
            why =
              "a line break is no character of the alphabet, as a MIME text \
               breaks its lines";
            text = "YQ==\n";
            bytes = None;
          };
          {
            why = "white space is no character of the alphabet";
            text = "Y Q==";
            bytes = None;
          };
          {
            why = "a single character is not a whole four";
            text = "a";
            bytes = None;
          };
        ];
    }
